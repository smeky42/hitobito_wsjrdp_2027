# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Moss
  # Calls the Moss API with the credentials handed in.
  #
  #   client = Wsjrdp::Moss::Client.new(base_url: …, client_id: …, client_secret: …, scope: "read")
  #   client.all("v1/users")                # every user, page after page, as hashes
  #   client.each("v1/teams").first(3)      # the same, lazily
  #   list = client.list("v1/files/search-query", body: {filters: …}, method: :post)
  #   list.to_a; list.total_items           # a search, paging in the body, and its total
  #   client.get("v1/teams", params: {department_id: …})
  #   client.post("v1/suppliers", body: {…}).location   # "/v1/suppliers/<id>" of the new record
  #
  # Each call names the token scope it needs: GET defaults to read, POST,
  # PUT and PATCH to write. A write token is only fetched when the
  # credentials' scope is "write"; "write" includes "read". Renews a token
  # before it runs out or after a 401. Tries any call again after a 429,
  # and a GET or a read-scoped POST also when Moss is busy or silent; any
  # other write that got no answer or a 5xx raises UnclearOutcome. Waits
  # for Moss's rate-limit window to reset when none are left. Keeps every
  # request and answer in #transcript, secrets cut out. Raises
  # Wsjrdp::Moss::Error.
  class Client
    PAGE_SIZE = 100
    # A token this close to running out is renewed first.
    TOKEN_MARGIN = 300
    # Tried again RETRIES times, after Retry-After (at most MAX_WAIT) or 1, 2 s.
    RETRY_STATUSES = [429, 502, 503, 504].freeze
    RETRIES = 2
    MAX_WAIT = 10
    # Waits at most this long for a rate-limit window to reset, else raises.
    RATE_LIMIT_MAX_WAIT = 60
    READ = "read"
    WRITE = "write"

    # What a POST answers: its body as a Hash and its Location header, nil
    # when it has none.
    Answer = Data.define(:body, :location)
    # One call as sent, and sent again on a retry.
    Request = Data.define(:method, :path, :params, :body, :scope, :headers)
    private_constant :Request

    attr_reader :transcript

    def initialize(base_url:, client_id:, client_secret:, scope: READ,
      clock: -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }, sleeper: ->(seconds) { sleep(seconds) },
      wall_clock: -> { Time.now.to_f })
      @base_url = base_url.to_s.chomp("/")
      @client_secret = client_secret
      @clock = clock
      @sleeper = sleeper
      @wall_clock = wall_clock
      @rate_limits = {}
      @transcript = Transcript.new(clock: clock)
      @tokens = {}
      @token_requests = granted_scopes(scope).to_h do |granted|
        [granted, TokenRequest.new(base_url: @base_url, client_id: client_id, client_secret: client_secret,
          scope: granted, transcript: @transcript)]
      end
    end

    def inspect = "#<#{self.class.name} #{@base_url}>"
    alias_method :to_s, :inspect

    # get, put and patch return the answer's body as a Hash, post an Answer.
    # headers are added to the request (e.g. "moss-trace-id"); they cannot
    # replace Authorization, Accept or Content-Type.
    def get(path, params: {}, scope: READ, headers: {})
      body_of(call_api(Request.new(:get, path, params, nil, scope, headers)))
    end

    def post(path, body: {}, params: {}, scope: WRITE, headers: {})
      response = call_api(Request.new(:post, path, params, body, scope, headers))
      Answer.new(body: body_of(response), location: response.headers["Location"])
    end

    def put(path, body: {}, params: {}, scope: WRITE, headers: {})
      body_of(call_api(Request.new(:put, path, params, body, scope, headers)))
    end

    def patch(path, body: {}, params: {}, scope: WRITE, headers: {})
      body_of(call_api(Request.new(:patch, path, params, body, scope, headers)))
    end

    # A Wsjrdp::Moss::List, read when iterated; it keeps its own total.
    def list(path, params: {}, body: nil, page_size: PAGE_SIZE, scope: READ, method: :get, headers: {})
      List.new(self, path, params: params, body: body, page_size: page_size, scope: scope, method: method,
        headers: headers)
    end

    def each(path, **options, &block) = list(path, **options).each(&block)

    def all(path, **options) = list(path, **options).to_a

    # A valid token of the scope asked for, fetched when there is none.
    def token(scope)
      request = @token_requests[scope]
      raise Error, "the credentials do not grant scope #{scope}" unless request

      held = @tokens[scope]
      return held[:token] if held && @clock.call < held[:expires_at]

      fresh = request.call
      @transcript.add_secret(fresh.access_token)
      lifetime = fresh.expires_in.is_a?(Integer) ? [fresh.expires_in - TOKEN_MARGIN, 0].max : Float::INFINITY
      @tokens[scope] = {token: fresh, expires_at: @clock.call + lifetime}
      fresh
    end

    private

    def call_api(request)
      response = send_once(request)
      if response.status == 401
        @tokens.delete(request.scope)
        response = send_once(request)
      end
      return response if response.success?

      error_class = unclear?(request, response) ? UnclearOutcome : Error
      raise error_class.from_response(response, secrets: secrets)
    end

    def unclear?(request, response) = !repeatable?(request) && response.status >= 500

    def body_of(response) = Wsjrdp::Moss.json_object(response.body)

    def send_once(request)
      with_retries(repeatable: repeatable?(request)) { send_request(request) }
    end

    # A write that got no answer may have been done; a POST with a read
    # token cannot have changed anything. A 429 was never done.
    def repeatable?(request) = request.method == :get || (request.method == :post && request.scope == READ)

    def granted_scopes(scope)
      SCOPE_GRANTS.fetch(scope.presence || READ) { raise Error, "unknown scope #{scope}" }
    end

    def send_request(request)
      access_token = token(request.scope).access_token
      wait_for_rate_limit(request.scope)
      url = "#{@base_url}/#{request.path}#{"?#{request.params.to_query}" if request.params.present?}"
      response = transmit(request, access_token, url)
      note_rate_limit(response)
      response
    end

    # A write that got no answer may have been done.
    def transmit(request, access_token, url)
      @transcript.run(request.scope.to_sym, method: request.method.to_s.upcase, url: url) do
        Wsjrdp::Moss.connection(@base_url).public_send(request.method, request.path) do |sent|
          sent.params.update(request.params)
          sent.headers.update(request.headers)
          sent.headers["Authorization"] = "Bearer #{access_token}"
          sent.headers["Accept"] = "application/json"
          next if request.body.nil?

          sent.headers["Content-Type"] = "application/json"
          sent.body = request.body.to_json
        end
      end
    rescue Error => e
      raise if repeatable?(request)

      raise UnclearOutcome.new(e.message, status: e.status)
    end

    def note_rate_limit(response)
      bucket = response.headers["X-RateLimit-Scope"]
      remaining = Integer(response.headers["X-RateLimit-Remaining"], exception: false)
      reset_at = Integer(response.headers["X-RateLimit-Reset"], exception: false)
      @rate_limits[bucket] = {remaining: remaining, reset_at: reset_at} if bucket && remaining && reset_at
    end

    # Moss counts a call against the rate limit of its token's scope.
    def wait_for_rate_limit(bucket)
      limit = @rate_limits[bucket]
      return unless limit && limit[:remaining] <= 0

      seconds = limit[:reset_at] - @wall_clock.call
      return if seconds <= 0

      if seconds > RATE_LIMIT_MAX_WAIT
        raise Error.new("Moss rate limit for #{bucket} until #{Time.at(limit[:reset_at]).utc.iso8601}", status: 429)
      end

      @sleeper.call(seconds.ceil)
      @rate_limits.delete(bucket)
    end

    def secrets = [@client_secret, *@tokens.values.map { |held| held[:token].access_token }]

    def with_retries(repeatable:)
      statuses = repeatable ? RETRY_STATUSES : [429]
      (0..RETRIES).each do |attempt|
        response = yield
        return response unless statuses.include?(response.status) && attempt < RETRIES

        @sleeper.call(wait(response.headers["Retry-After"], attempt))
      rescue Error => e
        raise unless repeatable && e.status.nil? && attempt < RETRIES

        @sleeper.call(wait(nil, attempt))
      end
    end

    def wait(retry_after, attempt) = (retry_after.to_s.match?(/\A\d+\z/) ? retry_after.to_i : attempt + 1).clamp(0, MAX_WAIT)
  end
end
