# frozen_string_literal: true

#  Copyright (c) 2026 German Contingent for the World Scout Jamboree 2027.
#
#  This file is part of hitobito_wsjrdp_2027 and licensed under the
#  Affero General Public License version 3 or later. See the COPYING
#  file at the top-level directory or at
#  https://github.com/smeky42/hitobito_wsjrdp_2027

require "spec_helper"

# Every request is stubbed (WebMock): no spec ever calls Moss. Hosts, ids,
# secrets and tokens are made up.
describe Wsjrdp::Moss::Client do
  let(:base_url) { "https://moss.example.org" }
  let(:secret) { "sk_made-up-secret-4711" }
  let(:now) { [1000.0] }
  let(:waits) { [] }
  let(:wall) { [1_800_000_000] }
  let(:client) do
    described_class.new(base_url: base_url, client_id: "kid_made-up", client_secret: secret, scope: "read",
      clock: -> { now.first }, sleeper: ->(seconds) { waits << seconds }, wall_clock: -> { wall.first })
  end

  def json(body, status: 200) = {status: status, body: body.to_json, headers: {"Content-Type" => "application/json"}}

  def stub_token(*tokens, expires_in: 3600)
    stub_request(:post, "#{base_url}/oauth2/token")
      .to_return(*tokens.map { |token| json({access_token: token, token_type: "Bearer", expires_in: expires_in}) })
  end

  def page(records, has_more:, page: 1, total: nil)
    json({data: records, meta: {apiVersion: "0.1.0", tracingId: "t",
                                pagination: {type: "offset", page: page, pageSize: 2, hasMore: has_more,
                                             totalItems: total}.compact}})
  end

  def stub_page(number, records, has_more:)
    stub_request(:get, "#{base_url}/v1/users?page=#{number}&page_size=2")
      .to_return(page(records, has_more: has_more, page: number))
  end

  it "reads every page until Moss says there are no more, with one token" do
    token = stub_token("token-a")
    stub_page(1, [{id: "u1"}, {id: "u2"}], has_more: true)
    stub_page(2, [{id: "u3"}], has_more: false)

    list = client.list("v1/users", page_size: 2)
    expect(list.pluck("id")).to eq(%w[u1 u2 u3])
    expect(token).to have_been_requested.once
    expect(list.total_items).to be_nil
  end

  it "reads lazily: taking the first records asks for the first page only" do
    stub_token("token-a")
    stub_page(1, [{id: "u1"}, {id: "u2"}], has_more: true)
    second = stub_page(2, [{id: "u3"}], has_more: false)

    expect(client.each("v1/users", page_size: 2).first(2).pluck("id")).to eq(%w[u1 u2])
    expect(second).not_to have_been_requested
  end

  it "passes filters along and keeps how many records Moss says there are, per list" do
    stub_token("token-a")
    stub_request(:get, "#{base_url}/v1/teams?department_id=d1&page=1&page_size=100")
      .to_return(page([{id: "t1"}], has_more: false, total: 1))
    stub_request(:get, "#{base_url}/v1/teams?department_id=d2&page=1&page_size=100")
      .to_return(page([{id: "t2"}], has_more: false, total: 7))

    first = client.list("v1/teams", params: {department_id: "d1"})
    second = client.list("v1/teams", params: {department_id: "d2"})
    expect([first.pluck("id"), second.pluck("id")]).to eq([%w[t1], %w[t2]])
    expect([first.total_items, second.total_items]).to eq([1, 7])
  end

  it "reads a search by POST page after page, paging in the body" do
    stub_token("token-a")
    url = "#{base_url}/v1/files/search-query"
    first = stub_request(:post, url).with(body: {filters: {q: "x"}, pagination: {page: 1, pageSize: 2}}.to_json)
      .to_return(page([{id: "f1"}, {id: "f2"}], has_more: true))
    stub_request(:post, url).with(body: {filters: {q: "x"}, pagination: {page: 2, pageSize: 2}}.to_json)
      .to_return(page([{id: "f3"}], has_more: false, page: 2))

    expect(client.all("v1/files/search-query", body: {filters: {q: "x"}}, page_size: 2, method: :post).pluck("id"))
      .to eq(%w[f1 f2 f3])
    expect(first.with(headers: {"Authorization" => "Bearer token-a"})).to have_been_requested
  end

  it "adds a call's own headers, on every page, but keeps its Authorization" do
    stub_token("token-a")
    traced = stub_request(:get, %r{\A#{base_url}/v1/users\?})
      .with(headers: {"moss-trace-id" => "trace-1", "Authorization" => "Bearer token-a"})
      .to_return(page([{id: "u1"}], has_more: true), page([{id: "u2"}], has_more: false, page: 2))

    client.all("v1/users", headers: {"moss-trace-id" => "trace-1", "authorization" => "Bearer other"})
    expect(traced).to have_been_requested.twice
  end

  it "fetches a new token once after a 401 and repeats the request" do
    stub_token("token-a", "token-b")
    stub_request(:get, "#{base_url}/v1/departments")
      .with(headers: {"Authorization" => "Bearer token-a"}).to_return(json({}, status: 401))
    stub_request(:get, "#{base_url}/v1/departments")
      .with(headers: {"Authorization" => "Bearer token-b"}).to_return(json({data: [{id: "d1"}]}))

    expect(client.get("v1/departments")["data"]).to eq([{"id" => "d1"}])
  end

  it "renews the token shortly before it runs out" do
    token = stub_token("token-a", "token-b", expires_in: 600)
    stub_request(:get, "#{base_url}/v1/departments").to_return(json({data: []}))

    client.get("v1/departments")
    now[0] += 299
    client.get("v1/departments")
    expect(token).to have_been_requested.once

    now[0] += 2
    client.get("v1/departments")
    expect(token).to have_been_requested.twice
  end

  describe "scopes" do
    let(:writer) do
      described_class.new(base_url: base_url, client_id: "kid_made-up", client_secret: secret, scope: "write",
        clock: -> { now.first }, sleeper: ->(seconds) { waits << seconds })
    end

    def stub_token_of(scope)
      stub_request(:post, "#{base_url}/oauth2/token").with(body: hash_including(scope: scope))
        .to_return(json({access_token: "token-#{scope}", token_type: "Bearer", expires_in: 3600, scope: scope}))
    end

    it "reads by GET and writes otherwise, unless a call names another scope" do
      stub_token_of("read")
      stub_token_of("write")
      read = stub_request(:get, "#{base_url}/v1/departments")
        .with(headers: {"Authorization" => "Bearer token-read"}).to_return(json({data: []}))
      search = stub_request(:post, "#{base_url}/v1/bank-transactions/search-query")
        .with(headers: {"Authorization" => "Bearer token-read"}, body: {query: "x"}.to_json).to_return(json({}))
      supplier = stub_request(:patch, "#{base_url}/v1/suppliers/s1")
        .with(headers: {"Authorization" => "Bearer token-write"}).to_return(json({}))
      guarded = stub_request(:get, "#{base_url}/v1/guarded")
        .with(headers: {"Authorization" => "Bearer token-write"}).to_return(json({}))

      writer.get("v1/departments")
      writer.post("v1/bank-transactions/search-query", body: {query: "x"}, scope: described_class::READ)
      writer.patch("v1/suppliers/s1", body: {name: "y"})
      writer.get("v1/guarded", scope: described_class::WRITE)
      expect([read, search, supplier, guarded]).to all(have_been_requested)
    end

    it "answers a POST with its body and the Location of the new record" do
      stub_token_of("write")
      stub_request(:post, "#{base_url}/v1/suppliers")
        .to_return(status: 201, body: {data: {id: "s1"}}.to_json,
          headers: {"Content-Type" => "application/json", "Location" => "/v1/suppliers/s1"})

      answer = writer.post("v1/suppliers", body: {name: "y"})
      expect(answer).to have_attributes(body: {"data" => {"id" => "s1"}}, location: "/v1/suppliers/s1")
    end

    it "refuses a write call without asking Moss when the credentials only read" do
      expect { client.post("v1/suppliers", body: {name: "y"}) }
        .to raise_error(Wsjrdp::Moss::Error, "the credentials do not grant scope write")
      expect(a_request(:any, /moss.example.org/)).not_to have_been_made
    end

    it "tries a POST again after no answer only when it has a read token" do
      stub_token_of("read")
      stub_token_of("write")
      search = stub_request(:post, "#{base_url}/v1/files/search-query").to_timeout.then.to_return(json({}))
      supplier = stub_request(:post, "#{base_url}/v1/suppliers").to_timeout

      writer.post("v1/files/search-query", scope: described_class::READ)
      expect { writer.post("v1/suppliers", body: {name: "y"}) }.to raise_error(Wsjrdp::Moss::Error, "no answer in time")
      expect(search).to have_been_requested.twice
      expect(supplier).to have_been_requested.once
    end

    it "names a write that got no answer or a server error unclear, but not a refused write or a read" do
      stub_token_of("read")
      stub_token_of("write")
      stub_request(:post, "#{base_url}/v1/suppliers").to_timeout
      stub_request(:patch, "#{base_url}/v1/suppliers/s1").to_return(json({}, status: 500))
        .then.to_return(json({errors: [{title: "Bad"}]}, status: 400))
      stub_request(:get, "#{base_url}/v1/departments").to_timeout

      expect { writer.post("v1/suppliers", body: {name: "y"}) }.to raise_error(Wsjrdp::Moss::UnclearOutcome)
      expect { writer.patch("v1/suppliers/s1", body: {name: "y"}) }.to raise_error(Wsjrdp::Moss::UnclearOutcome)
      expect { writer.patch("v1/suppliers/s1", body: {name: "y"}) }
        .to raise_error(an_instance_of(Wsjrdp::Moss::Error).and(having_attributes(status: 400)))
      expect { writer.get("v1/departments") }.to raise_error(an_instance_of(Wsjrdp::Moss::Error))
    end

    it "tries a write again after a 429, which Moss did not do" do
      stub_token_of("write")
      supplier = stub_request(:patch, "#{base_url}/v1/suppliers/s1")
        .to_return(status: 429, headers: {"Retry-After" => "4"}).then.to_return(json({}))

      writer.patch("v1/suppliers/s1", body: {name: "y"})
      expect(supplier).to have_been_requested.twice
      expect(waits).to eq([4])
    end
  end

  it "raises Moss's error with each of its problems and keeps no secret or token in the transcript" do
    stub_token("token-secret-a")
    stub_request(:get, "#{base_url}/v1/users?page=1&page_size=100")
      .to_return(json({errors: [{type: "ERR_SCOPE", title: "Forbidden", detail: "token-secret-a lacks a scope",
                                 pointer: "#/scope"}]}, status: 403))

    expect { client.all("v1/users") }.to raise_error(Wsjrdp::Moss::Error, "Forbidden: [entfernt] lacks a scope") { |error|
      expect(error.problems).to eq([Wsjrdp::Moss::Error::Problem.new(type: "ERR_SCOPE", title: "Forbidden",
        detail: "[entfernt] lacks a scope", pointer: "#/scope")])
    }
    expect(client.transcript.exchanges.size).to eq(2)
    expect(client.transcript.exchanges.inspect).not_to include("token-secret-a", secret)
  end

  it "names Moss's detail alone where it repeats the title" do
    stub_token("token-a")
    title = "Validation failed for property 'page_size'"
    stub_request(:get, "#{base_url}/v1/departments")
      .to_return(json({errors: [{title: title, detail: "#{title}: too big"}]}, status: 400))

    expect { client.get("v1/departments") }.to raise_error(Wsjrdp::Moss::Error, "#{title}: too big")
  end

  it "tries a read again after no answer or a busy Moss, waiting as Moss asks" do
    stub_token("token-a")
    stub_request(:get, "#{base_url}/v1/departments").to_timeout
      .then.to_return(status: 503, headers: {"Retry-After" => "3"})
      .then.to_return(json({data: [{id: "d1"}]}))

    expect(client.get("v1/departments")["data"]).to eq([{"id" => "d1"}])
    expect(waits).to eq([1, 3])
  end

  describe "rate limit" do
    def limited(remaining:, reset_in:)
      {status: 200, body: {data: []}.to_json,
       headers: {"Content-Type" => "application/json", "X-RateLimit-Scope" => "read",
                 "X-RateLimit-Remaining" => remaining.to_s, "X-RateLimit-Reset" => (wall.first + reset_in).to_s}}
    end

    it "waits for the window to reset when Moss says none are left" do
      stub_token("token-a")
      stub_request(:get, "#{base_url}/v1/departments").to_return(limited(remaining: 0, reset_in: 5))
        .then.to_return(limited(remaining: 29, reset_in: 60))

      2.times { client.get("v1/departments") }
      expect(waits).to eq([5])
    end

    it "raises instead of waiting longer than a minute, for any call with that token scope, without asking Moss" do
      stub_token("token-a")
      departments = stub_request(:get, "#{base_url}/v1/departments").to_return(limited(remaining: 0, reset_in: 600))

      client.get("v1/departments")
      expect { client.get("v1/departments") }.to raise_error(Wsjrdp::Moss::Error, /rate limit for read until/)
      expect { client.post("v1/files/search-query", scope: described_class::READ) }
        .to raise_error(Wsjrdp::Moss::Error, /rate limit for read until/)
      expect(departments).to have_been_requested.once
      expect(a_request(:post, "#{base_url}/v1/files/search-query")).not_to have_been_made
    end
  end

  it "gives up after the last try" do
    stub_token("token-a")
    stub_request(:get, "#{base_url}/v1/departments").to_timeout

    expect { client.get("v1/departments") }.to raise_error(Wsjrdp::Moss::Error, "no answer in time")
    expect(waits).to eq([1, 2])
  end

  it "reads a list by GET or POST only, and a GET list without a body" do
    expect { client.list("v1/users", method: :put) }.to raise_error(ArgumentError, /GET or POST/)
    expect { client.list("v1/users", body: {q: "x"}) }.to raise_error(ArgumentError, /no body/)
  end

  it "stops a list that never ends" do
    stub_const("Wsjrdp::Moss::List::MAX_PAGES", 2)
    stub_token("token-a")
    stub_request(:get, %r{\A#{base_url}/v1/users\?}).to_return(page([{id: "u"}], has_more: true))

    expect { client.all("v1/users") }.to raise_error(Wsjrdp::Moss::Error, /more than 2 pages/)
  end
end
