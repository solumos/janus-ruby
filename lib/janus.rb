# frozen_string_literal: true

# Janus -- Ruby gRPC Client
#
# Connects to a remote janus-server via gRPC.
#
# @example Connect to a gRPC server
#   client = Janus.new(server_url: 'localhost:50051')
#
# @example With TLS
#   client = Janus.new(server_url: 'janus.example.com:443', secure: true)
#
module Janus
  VERSION = '0.8.0'

  Entity = Struct.new(
    :id, :external_id, :name, :description, :metadata, :created_at, :updated_at,
    keyword_init: true
  )

  Book = Struct.new(
    :id, :entity_id, :name, :book_type, :currency,
    :metadata, :created_at, :updated_at,
    keyword_init: true
  )

  BookEntry = Struct.new(
    :id, :book_name, :debit, :credit, :currency,
    :book_balance, :entity_id,
    keyword_init: true
  )

  JournalEntry = Struct.new(
    :id, :idempotency_key, :effective_date, :metadata,
    :created_at, :reversed_at, :reversed_by_id, :reverses_id,
    :book_entries,
    keyword_init: true
  )

  BalanceResult = Struct.new(
    :book_id, :book_name, :balance, :currency, :as_of,
    keyword_init: true
  )

  # Money helpers
  module Money
    def self.cents(amount, currency = 'USD')
      { amount: amount, currency: currency }
    end

    def self.from_decimal(amount, currency = 'USD', decimals = 2)
      multiplier = 10**decimals
      { amount: (amount * multiplier).round, currency: currency }
    end

    def self.to_decimal(amount, decimals = 2)
      divisor = 10**decimals
      amount.to_f / divisor
    end
  end

  # gRPC-only Janus client
  class Client
    def initialize(server_url:, secure: false)
      require 'grpc'
      require 'json'
      require_relative 'janus/_generated/janus_pb'
      require_relative 'janus/_generated/janus_services_pb'

      credentials = secure ? :this_channel_is_secure : :this_channel_is_insecure
      @stub = ::Janus::V1::JanusService::Stub.new(server_url, credentials)
    end

    # --- Entity methods ---

    def create_entity(external_id:, name:, description: nil, metadata: nil)
      meta = metadata ? JSON.parse(metadata) : {}
      req = ::Janus::V1::CreateEntityRequest.new(
        external_id: external_id,
        name: name,
        metadata: meta
      )
      req.description = description if description
      resp = @stub.create_entity(req)
      map_entity(resp.entity)
    end

    def get_entity(external_id_or_id:)
      resp = @stub.get_entity(
        ::Janus::V1::GetEntityRequest.new(external_id_or_id: external_id_or_id)
      )
      return nil unless resp.entity
      map_entity(resp.entity)
    end

    def list_entities
      resp = @stub.list_entities(::Janus::V1::ListEntitiesRequest.new)
      resp.entities.map { |e| map_entity(e) }
    end

    # --- Book methods ---

    def create_book(name:, book_type:, entity_id:, currency: nil, metadata: nil)
      meta = metadata ? JSON.parse(metadata) : {}
      req = ::Janus::V1::CreateBookRequest.new(
        entity_external_id: entity_id,
        name: name,
        type: book_type,
        currency: currency || 'USD',
        metadata: meta
      )
      resp = @stub.create_book(req)
      map_book(resp.book)
    end

    def get_book(name_or_id:)
      resp = @stub.get_book(
        ::Janus::V1::GetBookRequest.new(type_or_id: name_or_id)
      )
      return nil unless resp.book
      map_book(resp.book)
    end

    def list_books(book_type: nil, entity_id: nil)
      req = ::Janus::V1::ListBooksRequest.new
      req.type = book_type if book_type
      req.entity_external_id = entity_id if entity_id
      resp = @stub.list_books(req)
      resp.books.map { |b| map_book(b) }
    end

    # --- Journal Entry methods ---

    def create_journal_entry(idempotency_key:, book_entries_json:, effective_date: nil, metadata: nil)
      entries = JSON.parse(book_entries_json)
      pb_entries = entries.map do |e|
        entry = ::Janus::V1::BookEntryInput.new(book: e['book'], metadata: e.fetch('metadata', {}))
        entry.debit = e['debit'] if e.key?('debit') && !e['debit'].nil?
        entry.credit = e['credit'] if e.key?('credit') && !e['credit'].nil?
        entry
      end

      meta = metadata ? JSON.parse(metadata) : {}
      req = ::Janus::V1::CreateJournalEntryRequest.new(
        idempotency_key: idempotency_key,
        book_entries: pb_entries,
        metadata: meta
      )
      req.effective_date = effective_date if effective_date
      resp = @stub.create_journal_entry(req)
      map_journal_entry(resp.journal_entry)
    end

    def get_journal_entry(id:)
      resp = @stub.get_journal_entry(
        ::Janus::V1::GetJournalEntryRequest.new(id: id)
      )
      return nil unless resp.journal_entry
      map_journal_entry(resp.journal_entry)
    end

    def get_journal_entry_by_key(key:)
      resp = @stub.get_journal_entry_by_key(
        ::Janus::V1::GetJournalEntryByKeyRequest.new(idempotency_key: key)
      )
      return nil unless resp.journal_entry
      map_journal_entry(resp.journal_entry)
    end

    def reverse_journal_entry(entry_id:, idempotency_key:, reason: nil)
      req = ::Janus::V1::ReverseJournalEntryRequest.new(
        entry_id: entry_id,
        idempotency_key: idempotency_key
      )
      req.reason = reason if reason
      resp = @stub.reverse_journal_entry(req)
      map_journal_entry(resp.journal_entry)
    end

    # --- Balance methods ---

    def get_balance(book:)
      resp = @stub.get_balance(
        ::Janus::V1::GetBalanceRequest.new(book: book)
      )
      map_balance(resp)
    end

    def get_balances(books:)
      resp = @stub.get_balances(
        ::Janus::V1::GetBalancesRequest.new(books: books)
      )
      resp.balances.map { |b| map_balance(b) }
    end

    # --- Lifecycle ---

    def close
      # no-op for gRPC (channel managed by grpc gem)
    end

    private

    def map_entity(e)
      Entity.new(
        id: e.id,
        external_id: e.external_id,
        name: e.name,
        description: e.description.empty? ? nil : e.description,
        metadata: e.metadata.to_h.to_s,
        created_at: e.created_at ? e.created_at.seconds.to_s : '',
        updated_at: e.updated_at ? e.updated_at.seconds.to_s : ''
      )
    end

    def map_book(b)
      Book.new(
        id: b.id,
        entity_id: b.entity_id,
        name: b.name,
        book_type: b.type.empty? ? 'asset' : b.type,
        currency: b.currency,
        metadata: b.metadata.to_h.to_s,
        created_at: b.created_at ? b.created_at.seconds.to_s : '',
        updated_at: b.updated_at ? b.updated_at.seconds.to_s : ''
      )
    end

    def map_book_entry(be)
      BookEntry.new(
        id: be.id,
        book_name: be.book_name,
        debit: be.respond_to?(:has_debit?) && be.has_debit? ? be.debit : nil,
        credit: be.respond_to?(:has_credit?) && be.has_credit? ? be.credit : nil,
        currency: be.currency,
        book_balance: be.book_balance,
        entity_id: be.entity_id.empty? ? nil : be.entity_id
      )
    end

    def map_journal_entry(je)
      JournalEntry.new(
        id: je.id,
        idempotency_key: je.idempotency_key,
        effective_date: je.effective_date,
        metadata: je.metadata.to_h.to_s,
        created_at: je.created_at ? je.created_at.seconds.to_s : '',
        reversed_at: je.reversed_at ? je.reversed_at.seconds.to_s : nil,
        reversed_by_id: nil,
        reverses_id: je.respond_to?(:has_reverses_id?) && je.has_reverses_id? ? je.reverses_id : nil,
        book_entries: je.book_entries.map { |be| map_book_entry(be) }
      )
    end

    def map_balance(b)
      BalanceResult.new(
        book_id: b.book_id,
        book_name: b.book_name,
        balance: b.balance,
        currency: b.currency,
        as_of: b.as_of ? b.as_of.seconds.to_s : ''
      )
    end
  end

  # Module-level constructor for convenience
  def self.new(server_url:, secure: false)
    Client.new(server_url: server_url, secure: secure)
  end
end
