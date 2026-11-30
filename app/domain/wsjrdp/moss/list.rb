# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

module Wsjrdp::Moss
  # Every record of one Moss list (its "data"), page after page, until Moss
  # says there are no more. Moss pages by offset, so a record may repeat and
  # another be skipped; compare with #total_items. A GET pages in its
  # params, a search by POST in its body.
  #
  #   list = client.list("v1/users", params: {sort: "name"})
  #   list.to_a          # every user, as hashes
  #   list.total_items   # how many Moss said there are, once read
  class List
    include Enumerable

    # Guards against a list that never says it is complete.
    MAX_PAGES = 1000
    METHODS = %i[get post].freeze

    # How many records Moss said the list has; nil until read or when it
    # did not say.
    attr_reader :total_items

    def initialize(client, path, params:, body:, page_size:, scope:, method:, headers:)
      raise ArgumentError, "a list is read by GET or POST, not #{method}" unless METHODS.include?(method)
      raise ArgumentError, "a GET list has no body" if method == :get && body

      @client = client
      @path = path
      @params = params
      @body = body || {}
      @page_size = page_size
      @scope = scope
      @method = method
      @headers = headers
    end

    def each
      return enum_for(:each) unless block_given?

      page = 0
      loop do
        raise Error, "more than #{MAX_PAGES} pages of #{@path}" if (page += 1) > MAX_PAGES

        body = page_body(page)
        @total_items = body.dig("meta", "pagination", "totalItems")
        Array(body["data"]).each { |record| yield record }
        break unless body.dig("meta", "pagination", "hasMore")
      end
    end

    private

    def page_body(page)
      if @method == :get
        @client.get(@path, params: @params.merge(page: page, page_size: @page_size), scope: @scope, headers: @headers)
      else
        @client.post(@path, body: @body.merge(pagination: {page: page, pageSize: @page_size}), params: @params,
          scope: @scope, headers: @headers).body
      end
    end
  end
end
