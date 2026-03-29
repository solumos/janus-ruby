# janus-ledger

Ruby gRPC client for the Janus double-entry accounting engine.

## Install

```ruby
gem 'janus-ledger'
```

Or install directly:

```bash
gem install janus-ledger
```

## Quick Start

```ruby
require 'janus'

ledger = Janus::Client.new(server_url: 'your-janus-server:50051')

entity = ledger.create_entity(external_id: 'org-1', name: 'Acme Corp')

ledger.create_book(name: 'Cash', type: 'asset', currency: 'USD', entity_external_id: 'org-1')
ledger.create_book(name: 'Revenue', type: 'liability', currency: 'USD', entity_external_id: 'org-1')

entry = ledger.create_journal_entry(
  idempotency_key: 'sale-001',
  book_entries: [
    { book: 'cash', debit: 10_000 },
    { book: 'revenue', credit: 10_000 }
  ]
)

balance = ledger.get_balance('cash')
puts "Cash balance: #{balance.balance} #{balance.currency}"
```

## License

MIT
