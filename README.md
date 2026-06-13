# MaquinaNewsletters

A mountable Rails 8 engine for drafting, approving, scheduling, and batch-sending
HTML newsletters (ActionText + Trix) from a host app's backstage area.

## Installation

Add to your Gemfile and bundle:

```ruby
gem "maquina_newsletters"
```

Mount the engine (typically under your backstage area):

```ruby
# config/routes.rb
mount MaquinaNewsletters::Engine => "/backstage/newsletters"
```

## Configuration

Configure the engine in an initializer:

```ruby
# config/initializers/maquina_newsletters.rb
MaquinaNewsletters.configure do |config|
  # Recipient resolution — which records receive a newsletter.
  config.recipient_model      = "User"          # constantized at use-time
  config.recipient_scope      = :active         # a scope returning a relation
  config.recipient_email_attr = :email_address  # the email column

  # Base controller — see "Authentication" below.
  config.base_controller_class = "BackstageController"
end
```

If the initializer is absent, the defaults shown above are used (except
`base_controller_class`, which defaults to `"ActionController::Base"`).

## Authentication

**The engine does not authenticate. Authentication is the host's responsibility.**
This mirrors [rails/mission_control-jobs](https://github.com/rails/mission_control-jobs).

The engine's controllers inherit from a **configurable base controller**:

```ruby
config.base_controller_class = "BackstageController"
```

- The value is a String, constantized at load time.
- It defaults to `"ActionController::Base"`, so the engine runs standalone.
- Point it at your app's authenticated base controller (e.g. a `BackstageController`
  that already gates the backstage area with HTTP Basic Auth, a session check, etc.).
  Whatever auth that controller enforces automatically protects the engine, because
  every engine controller inherits from it.

### Optional fallback: built-in HTTP Basic Auth

For hosts whose base controller does **not** already authenticate, the engine ships
an optional HTTP Basic Auth fallback (off by default). Enable it with credentials:

```ruby
MaquinaNewsletters.configure do |config|
  config.http_basic_auth_enabled  = true
  config.http_basic_auth_user     = ENV["NEWSLETTERS_USER"]
  config.http_basic_auth_password = ENV["NEWSLETTERS_PASSWORD"]
end
```

When `http_basic_auth_enabled` is `true`:
- with a user and password configured, the engine challenges with HTTP Basic Auth;
- enabled but **without** credentials, it fails closed (401 on every request).

Leave it disabled when your base controller already handles auth — don't stack both.

## Usage

Visit the mount path (e.g. `/backstage/newsletters`) to draft, approve, schedule,
test-send, and send newsletters. See `specs/maquina_newsletters.html` for the full
spec and `specs/maquina_newsletters.sidecar.md` for binding errata.

## Contributing

Run the test suite from the engine root: `bin/rails test`.

## License

The gem is available as open source under the terms of the
[MIT License](https://opensource.org/licenses/MIT).
