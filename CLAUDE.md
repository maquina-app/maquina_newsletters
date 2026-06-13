# MaquinaNewsletters — Engine Notes

This file follows the same convention as the parent recuerd0-deploy repo's `CLAUDE.md`: it's a context-loading document for future Claude Code (or other agent) sessions that pick up work in this engine.

## What This Repo Is

A **mountable Rails 8 engine** that provides newsletter drafting, approval, scheduling, and batched sending for any host Rails app. See `specs/maquina_newsletters.html` for the full 15-section spec (source of truth) and `tasks/maquina_newsletters.md` for the 45-task implementation plan.

Mount path: `/backstage/newsletters`. Theming: assumed from the host app's `maquina_components` setup (no vendored theme). Tests: minitest + fixtures, no mocks/stubs.

## Conventions

- All `require` statements use `frozen_string_literal: true` magic comment at the top.
- All classes are namespaced under `MaquinaNewsletters::`.
- All test files wrap test classes in `module MaquinaNewsletters` to avoid collisions with the host app / dummy app.
- `lib/`, `app/`, `config/`, `db/` follow the standard Rails engine layout.
- `test/dummy/` is the dummy app — a minimal Rails app that hosts the engine for tests.

## Commands

> **CRITICAL:** All `bin/rails` commands must be run from the **engine root directory** (not from `test/dummy/`). The engine's `bin/rails` is special — it sets `APP_PATH` to `test/dummy/config/application` and `ENGINE_PATH` to `lib/maquina_newsletters/engine`. Running from `test/dummy/` is a different invocation and the engine migrations won't be picked up correctly.

```bash
# Run all tests (from engine root)
bin/rails test

# Run a specific test file
bin/rails test test/models/maquina_newsletters/newsletter_test.rb

# Run a specific test by line number
bin/rails test test/models/maquina_newsletters/newsletter_test.rb:6

# Open a console in the dummy app
bin/rails console

# Create / migrate the dummy app's database (from engine root)
bin/rails db:create
bin/rails db:migrate
bin/rails db:migrate RAILS_ENV=test

# Lint (Standard, via standardrb) — autocorrect with --fix
bin/standardrb
bin/standardrb --fix

# Full CI pipeline (style + tests), modeled on Rails 8.1's bin/ci
bin/ci

# Build the gem
gem build
```

## Development workflow

**While working on code**, run the *specific* test for what you're touching for a
fast feedback loop, e.g. `bin/rails test test/models/maquina_newsletters/newsletter_test.rb`
(or `:LINE` for a single test) — don't run the whole suite on every change.

**Before considering any change done**, run `bin/ci` to confirm everything is
green (it runs `bin/standardrb` then the full `bin/rails test`). Treat a green
`bin/ci` as the bar for "done" — fix style with `bin/standardrb --fix` and any
failing tests until it passes. This is the standard loop: narrow test while
iterating → `bin/ci` to confirm.

## Context management

When the PM tells you to "clear your context" or "compact", the correct command is:

```
/compact
```

Not `/new` (which starts a brand new session and loses identity). `/compact` summarizes the old context while keeping the same session, so role continuity is preserved.

**The PM will not send the command in a message.** They will ASK you to run it (because a message containing a command is just text — you have to actually execute it in your session). When they ask, run `/compact` in your session, then send them a confirmation ping via intercom. The PM will then send the re-fill in a new message.

## Gotchas

- **Run `bin/rails` from the engine root, not from `test/dummy/`** — The engine's `bin/rails` is wired to load the engine AND the dummy app together. Running from `test/dummy/` works for some things (like `bin/rails console`) but `db:migrate` from the wrong directory silently produces a half-broken state (migrations marked "up" in `schema_migrations` but tables not actually created). // T09
- **Engine migrations auto-register — do NOT append them manually** — A mounted `Rails::Engine` is automatically part of `Rails.application.migration_railties`, so `db:migrate` (dummy app or host) already finds the engine's `db/migrate/`. Adding an `initializer "...append_migrations"` that pushes the path into `app.config.paths["db/migrate"]` registers it twice and raises `ActiveRecord::DuplicateMigrationNameError`. Host apps that want to copy migrations in can run `bin/rails railties:install:migrations`. (Earlier notes here claimed the initializer was required — that was wrong and caused the duplicate-migration error.) // T09
- **Do NOT manually require engine lib in the dummy app or test_helper** — The engine is declared via `gemspec` in the root Gemfile, so `Bundler.require` (run when the dummy app boots) loads `maquina_newsletters` and all of its `lib/` code. `test_helper.rb` only needs `require_relative "dummy/config/environment"`. Avoid hardcoded absolute-path requires (machine-specific) and `Dir.glob("../lib/...")` (relative to CWD, silently matches nothing). // T06
- **The dummy app has no Gemfile of its own** — It is loaded through the engine's root Gemfile/bundle. Do not add `test/dummy/Gemfile`, `test/dummy/Gemfile.lock`, `test/dummy/.bundle`, or `test/dummy/vendor/` — a separate dummy bundle can pin a different Rails version than the engine and shadow the real one. // T09
- **Controller tests need `@routes = Engine.routes`** — Route helpers in controller/integration tests resolve against the dummy app by default, not the engine. Must set `@routes = Engine.routes` in the setup block to make route helpers work correctly. // T05
- **Engine routing tests use `assert_recognizes` with the full mounted path** — `assert_generates` with `@routes = Engine.routes` is ignored in Rails 8 (it falls back to `Rails.application.routes`), generating paths with the mount prefix. Route *recognition* tests work correctly: use `assert_recognizes` against the full mounted path (`/backstage/newsletters/...`). The controller class must exist (even as a stub) because `assert_recognizes` verifies it's loadable. // T18
- **Inside the engine's views/controllers, use ENGINE-RELATIVE route helpers** — Because the engine is `isolate_namespace`d, code *inside* the engine refers to its own routes with bare helpers (`newsletters_path`, `new_newsletter_path`, `newsletter_approval_path(n)`), NOT the host-prefixed `maquina_newsletters_*` form. The `maquina_newsletters_*` (and `main_app.*`) prefixes are only for the HOST app reaching across the mount. Using the prefixed form inside the engine raises `undefined local variable or method '..._path'` at render time. // views
- **The dummy app uses the REAL maquina_components gem (published RubyGems release)** — `gem "maquina-components", "~> 0.4"` (released gem, NOT a `path:`/sibling checkout — it must resolve on CI and other machines without `../maquina_components`) provides the component partials (`components/_card`, `_badge`, …) and helper modules (`MaquinaComponents::TableHelper#simple_table`, `ToggleGroupHelper#toggle_group_simple`, `IconsHelper#icon_for`, …). The dummy app sets `include_all_helpers = true` so those helpers reach engine views. Do NOT re-add stub component partials/helpers under `test/dummy/app/views/components/` or `components_helper.rb` — app-level views shadow the gem's engine views and silently override the real components. // maquina-components
- **Engine auth is host-delegated (mission_control-jobs pattern)** — The engine does NOT authenticate. `MaquinaNewsletters::ApplicationController` inherits from `MaquinaNewsletters.base_controller_class.constantize` (default `"ActionController::Base"`); a host points it at its authenticated base controller (the dummy sets `"BackstageController"`, which carries the HTTP Basic Auth). An optional `BasicAuthentication` concern (config `http_basic_auth_enabled/user/password`, off by default) is a fallback for hosts without an authenticating base controller. // auth
- **The engine's `bin/rails` can't run `*:install` tasks (they use `app:template`)** — `bin/rails tailwindcss:install` / `importmap:install` / `turbo:install` / `stimulus:install` fail with `Unrecognized command "app:template"` because the engine wrapper doesn't dispatch that subcommand. Apply the installers' documented steps manually instead. Likewise the Tailwind build is `bin/rails app:tailwindcss:build` (note the `app:` prefix), not `tailwindcss:build`. // frontend-install
- **`perform_enqueued_jobs` does not drain mid-run re-enqueues** — `SendBatchJob` enqueues the next batch with `wait: 1.day` *during* its own run. A single `perform_enqueued_jobs` runs only the jobs enqueued before the call, so a batched send stops at `sending`. In tests, drain the chain with a bounded loop: `10.times { break if enqueued_jobs.empty?; perform_enqueued_jobs }`. (`perform_enqueued_jobs` ignores the `wait`/`at` delay by default, so no time-travel is needed.) // T40
- **Render the ActionText body through `newsletter_body`, never bare `<%= @newsletter.body %>`** — Action Text renders Active Storage image attachments via the host's `active_storage/blobs/_blob` partial, which calls `image_tag blob.representation(...)` → `polymorphic_url`, which only resolves against a route set that has the `rails_blob`/`rails_representation` routes (the HOST app's). During a request Action Text renders with the *current* controller's view context as its renderer; because this engine is `isolate_namespace`d that context carries the ENGINE route set, so a bare body render raises `Can't resolve image into URL: undefined method 'to_model' for ActiveStorage::VariantWithRecord`. The `newsletter_body(newsletter)` helper wraps the render in `ActionText::Content.with_renderer(...)` using `ActionText::Content.action_controller_renderer` — a renderer built on a bare `ActionController::Base` whose routes ARE the app's — so attachment URLs resolve. Used by the show view AND the mailer (`ApplicationMailer` does `helper MaquinaNewsletters::ApplicationHelper`). That renderer has NO request, so without an explicit host it builds URLs against ActionDispatch's placeholder `example.org` (broken images). `newsletter_body` therefore feeds the renderer an explicit host via `renderer.new(http_host:, https:)`: the live `request` host on the web (so the show page uses the real host) and the mailer's `default_url_options` host in emails (so delivered mail gets absolute URLs). The host must still set `config.action_mailer.default_url_options` for emails (the dummy dev env sets `{ host: "localhost", port: 3000 }`). Regression tests assert the host (`test/integration/maquina_newsletters/{body_attachment_render,mailer_attachment}_test.rb`). // actiontext-activestorage-engine
- **The email preview renders the ActionText body inline, not via an iframe** — The show page renders `@newsletter.body` directly inside a `.newsletter-prose` region (styled in `engine.css`, which also carries the image-constraint CSS that previously lived in the mailer template). There is NO `previews` controller/route anymore — it only ever fed the dropped iframe. The mailer's own `issue.html.erb` keeps its image CSS for the real send. // ui-redesign
- **State transitions are resourceful, not custom actions** — `approve/back_to_draft → newsletter_approval_path` (POST/DELETE), `schedule/unschedule → newsletter_schedule_path` (POST/DELETE), `send_now → newsletter_delivery_path` (POST), `test_send → newsletter_test_delivery_path` (POST). Controllers live under `MaquinaNewsletters::Newsletters::` via `scope module: :newsletters` (controller-only namespace, no path segment) and read the parent via `params[:newsletter_id]` (shared `NewsletterScoped` concern). All non-GET redirects use `status: :see_other` (303) and the engine layout opts into Turbo `morph`+`scroll: preserve`. // resourceful-refactor
- **Tailwind for engines: ship an `engine.css`, never cross-repo `@source`** — Use tailwindcss-rails' engine support. This engine ships `app/assets/tailwind/maquina_newsletters/engine.css` with an INTRA-gem `@source "../../../views/"` (relative to that file, so it travels with the gem). The host opts in with `@import "../builds/tailwind/maquina_newsletters"` (and `maquina_components_engine`) in its `app/assets/tailwind/application.css` — NO host-side `@source` pointing at the gem/engine. Run `bin/rails app:tailwindcss:engines` to (re)generate the bridges. The generated bridges under `test/dummy/app/assets/builds/tailwind/` embed MACHINE-ABSOLUTE paths to the gem checkout, so `app/assets/builds/*` is gitignored (only `.keep` tracked) and rebuilt by `bin/rails app:tailwindcss:build`. Don't commit build output or hand-write relative cross-repo `@source` paths. // tailwind-engines
- **Engine pages render with the ENGINE layout, not the dummy's** — `app/views/layouts/maquina_newsletters/application.html.erb` is what wraps engine views (Rails picks the layout matching the controller's module). So the Tailwind/Trix stylesheets and `javascript_importmap_tags` must live in the ENGINE layout, each guarded (`respond_to?`/`begin..rescue`) so the engine still renders in a host that lacks that asset stack. Putting them only in `test/dummy/app/views/layouts/application.html.erb` does nothing for engine pages. // engine-layout
- **The dummy app runs Solid Queue in DEVELOPMENT (single DB, in Puma)** — Scheduling is plain ActiveJob (`Scheduler.call → newsletter.enqueue_send → SendBatchJob.set(wait_until:).perform_later`). The engine is adapter-agnostic; the *dummy host* uses Solid Queue so scheduled/`wait_until` sends actually fire in dev. It's single-database: the `solid_queue_*` tables live in the dummy's primary sqlite DB (migration `test/dummy/db/migrate/*_create_solid_queue_tables.rb`, no `connects_to`). `config.active_job.queue_adapter = :solid_queue` is set ONLY in `test/dummy/config/environments/development.rb`; the worker+dispatcher run inside Puma via `plugin :solid_queue unless Rails.env.test?` in `test/dummy/config/puma.rb`, so `bin/rails server` is enough — no separate `bin/jobs`. The **test** suite is untouched (ActiveJob `:test` adapter via `ActiveJob::TestHelper` + `perform_enqueued_jobs`); don't set solid_queue in test or the perform_enqueued_jobs drain loop breaks. `solid_queue` is in the root Gemfile (host/dummy dep), NOT the gemspec. // solid-queue-dummy
- **ActionText/Trix over importmap** — The body editor needs `pin "trix"` and `pin "@rails/actiontext", to: "actiontext.esm.js"` in `config/importmap.rb` plus `import "trix"` / `import "@rails/actiontext"` in `app/javascript/application.js`; Trix toolbar CSS is `stylesheet_link_tag "trix"` (served by the `action_text-trix` gem) in the engine layout. Without the JS pins the `<trix-editor>` renders but is inert. // trix-importmap
- **Active Storage image variants need a processor (image_processing + libvips/ImageMagick)** — Body images render through `blob.representation(...)` (the host's `_blob` partial), which resizes a variant. Without the `image_processing` gem AND a system image library, `/rails/active_storage/representations/...` returns **500** ("Generating image variants require the image_processing gem"). `image_processing` is in the root Gemfile (host/dummy dep); libvips is the system lib. ruby-vips is FFI (no native build at `bundle install`) and loads libvips lazily, so CI without libvips is fine as long as tests don't actually *process* a variant (the committed tests only generate the URL). // activestorage-variants
- **Standard + bin/ci wiring** — Lint is **Standard**, added as a **gemspec development dependency** (tool for the gem). `.rubocop.yml` lives at the gem root and inherits Standard (`inherit_gem: { standard: config/base.yml }` + `plugins: - standard`) so rubocop/editors share the ruleset; `bin/standardrb` is the canonical runner. `.standard.yml` has `ignore: test/dummy/**/* and vendor/**/*` — note `bin/standardrb` honors `.standard.yml` but plain `bin/rubocop` does NOT, so a rubocop-based CI step would lint the dummy and fail. `bin/ci` is modeled on Rails 8.1's `ActiveSupport::ContinuousIntegration` but adapted for an engine (no `config/boot`): it does `require "bundler/setup"; require "active_support"; require "active_support/continuous_integration"` then `require_relative "../config/ci"`; `config/ci.rb` runs `bin/standardrb` then `bin/rails test`. `.github/workflows/ci.yml` just runs `bin/ci` (NOT the generated `bin/rubocop` + `db:test:prepare` steps — `db:test:prepare` isn't recognized by the engine wrapper, and `bin/rails test` auto-prepares the test DB from `schema.rb`). // standardrb-ci
- **maquina_components layout traps** — `data-component="form"` is `display: grid`, so a form's *direct-child* controls stretch full-width; wrap submit buttons in `data-form-part="actions"` (flex, content-width, left-aligned) or omit `data-component="form"` and use a plain flex row. The `date_picker` component is **date-only** (no time) — pair it with a time `<select>` and compose. Its popover uses CSS anchor positioning (`position-area`), which Safari lacks, so the engine's `engine.css` forces it ABOVE the trigger with a `@supports not (position-area: bottom)` fallback + `z-index` + full-width-in-group rules. // maquina-components-forms
- **Scheduling is one decision at the approve step** — Send timing/batching are NOT on the compose form (subject + body only). `scheduled_at` is written ONLY by `Newsletters::SchedulesController#create`: it composes the date-picker date + time-`<select>` (`newsletter_time_options`, 8am–8pm/30min) via `Newsletter.compose_datetime(date, time)`, and if the result is in the past it rolls forward to the next 30-minute slot (`future_send_time`/`next_half_hour`) and says so in the flash. So a draft/approved issue has `scheduled_at = nil` (the show page's read-only summary only appears once scheduled/sending/sent/failed). There are NO `scheduled_on`/`scheduled_time` model attributes anymore — only the `scheduled_time` getter (for form pre-fill) and the `compose_datetime` class method. // scheduling
