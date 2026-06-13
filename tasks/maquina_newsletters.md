# MaquinaNewsletters — Implementation Tasks

**Spec:** [`../specs/maquina_newsletters.html`](../specs/maquina_newsletters.html)
**Sidecar (binding errata):** [`../specs/maquina_newsletters.sidecar.md`](../specs/maquina_newsletters.sidecar.md) — where the sidecar and the HTML spec disagree, **the sidecar wins**. Tasks below carry inline `> **Sidecar:**` callouts wherever an item changes the task.
**Date:** 2026-06-12
**Engine:** `MaquinaNewsletters` (Rails 8 mountable engine)
**Mount path:** `/backstage/newsletters`
**Test approach:** minitest + fixtures, no mocks/stubs (per spec §13)
**Work style:** Execute tasks one at a time, top to bottom. Mark status as you go.

---

## Tracking

| Phase | Status | Done | Total |
|---|---|---|---|
| 0. Engine Skeleton | done | 5 | 5 |
| 1. Configuration & Engine | done | 4 | 4 |
| 2. Database & Models | done | 6 | 6 |
| 3. Mailer & Email Rendering | done | 4 | 4 |
| 4. Routes, Auth & Controllers | done | 6 | 6 |
| 5. UI Views (Hotwire + maquina_components) | done | 5 | 5 |
| 6. Scheduling & Batching | done | 3 | 3 (T30 cancelled) |
| 7. Test Suite (minitest) | mostly done | 7 | 8 |
| 8. Deployment & Documentation | pending | 0 | 3 |
| **Total** | — | **40** | **44** |

Current task: **T41 — Run the full suite (green: 71 runs, 0 failures)**, then Phase 8 (T42–T45: README, deploy docs, final simplifier/ui sweeps).

**Sidecar review pass (this session):** reviewed tasks against the sidecar with subagents and made the engine work end-to-end (71 runs green, including a real draft→approved→scheduled→sending→sent integration test). Done: Sidecar B (preview member route), C1 (stable recipient order), A1–A4 + C3 (SendBatchJob send path; Pattern A / T30 cancelled), D (test corrections). Plus two user-requested refactors: **resourceful controllers** (nested `approval`/`schedule`/`delivery`/`test_delivery`/`preview` resources) and **maquina_components helper adoption** (`simple_table`/`toggle_group_simple`/`pagination_nav`, faithful dummy-app helper impls). Remaining: Phase 8 (deploy/docs) and wiring real Pagy pagination (T42).

Tasks marked `[ ]` are pending, `[~]` are in progress, `[x]` are done, `[!]` are blocked, `[-]` are cancelled.

**Sidecar deltas (read before resuming):**
- **T18** is marked `[x]` but **must be reopened** — preview routing is wrong (Sidecar B).
- **T30** is **cancelled** (`[-]`) — `MarkSentIfCompleteJob` is unimplementable; folded into T29 (Sidecar A4). Effective v1 task count is **44**.
- **T29** absorbs the bulk of the send-path corrections (Sidecar A1–A4, C3); **T31/T32** are simplified accordingly.

See `tasks/maquina_newsletters.yml` for the machine-readable status snapshot.

---

## Required Skills (load before starting relevant work)

These three skills are **LLM instruction sets** (not CLI commands) that get loaded into the developer's session as context. Each one teaches a specific way of thinking about code and provides a checklist the dev should follow.

**How to "load" a skill:** in the developer's pi session, invoke the skill loading mechanism (the session's tool surface, typically `skill <name>` or the session's slash-command UI) so the skill's `SKILL.md` content becomes part of the dev's context. After loading, the dev reads the skill's instructions and applies them.

> The dev is **NOT** running a CLI like `rails-simplifier ./app/models/foo.rb` or `bin/maquina-ui check`. The skill is loaded as context; the dev then applies its rules to the code by hand.

The three skills in this project:

| Skill | What it is | When the dev loads it |
|---|---|---|
| `rails-simplifier` | A 37signals-style Ruby on Rails code review checklist (rich models, CRUD resources, no service objects, money as cents, etc.) | **After** writing or modifying any model, controller, mailer, job, or `lib/` Ruby class. Dev loads it, reads the checklist, applies suggestions, reports what was applied. |
| `maquina-ui-standards` | A `maquina_components` usage guide (partials, helpers, data attributes, Tailwind 4 `@theme`, shadcn/ui conventions) | **Before and during** any view, layout, form, partial, or component work. Dev loads it, references its component catalog (`references/component-catalog.md`), applies maquina_components patterns. |
| `better-stimulus` | A Stimulus controller pattern guide (targets/values/outlets, `connect`/`disconnect` lifecycle, teardown) | **Before** writing any Stimulus controller. **Not required in v1** (the engine ships no custom Stimulus controllers), but load it the moment a controller is added in v1.x or v2. |

**v1 Stimulus reality:** The engine does not ship any custom Stimulus controllers. Trix is the body editor (no custom JS), Turbo is built-in for navigation/stream updates, and the filter pills / date picker / dropdown menu are all served by `maquina_components` helpers (which ship their own Stimulus controllers internally). If a v1.1 feature ever needs a custom controller (e.g., a "send test to multiple addresses" inline widget), load `better-stimulus` at that point.

**How to use them in practice:**

- **Model task (e.g., T11):** Write the model → run tests → then run `rails-simplifier` on the changed file and apply any suggestions that don't break tests.
- **View task (e.g., T25):** Load `maquina-ui-standards` first → reference its component catalog (`references/component-catalog.md`) and helpers reference (`references/helpers-reference.md`) → write the view → verify against `references/spec-checklist.md`.
- **Stimulus task (none in v1, but documented for future):** Load `better-stimulus` first → follow its controller template → verify teardown works with Turbo navigation.
- **Mailer task (T15–T17):** The mailer is a Rails class, so `rails-simplifier` applies after. The view (`issue.html.erb`) uses inline CSS (no maquina_components — email clients don't support CSS variables), so `maquina-ui-standards` does **not** apply to the mailer view.

---

## Knowledge: the test/dummy app

> **Critical for engine work.** A Rails engine gem includes a `test/dummy/` directory holding a minimal Rails app. The engine is mounted into this dummy app for testing. This is the environment that runs when you execute `bin/test` from the engine root.

| Concept | What it means in this engine |
|---|---|
| **Dummy app** | `engines/maquina_newsletters/test/dummy/` — a minimal Rails 8 app that mounts the engine. |
| **Engine code** | `engines/maquina_newsletters/{app,lib,config,db}/` — the gem itself. |
| **Dummy app's User model** | `engines/maquina_newsletters/test/dummy/app/models/user.rb` — must define `User < ApplicationRecord` with `scope :active, -> { ... }` (matches the engine's default `recipient_model` / `recipient_scope`). |
| **Dummy app's routes** | `engines/maquina_newsletters/test/dummy/config/routes.rb` — must `mount MaquinaNewsletters::Engine => "/backstage/newsletters"`. |
| **Dummy app's fixtures** | `engines/maquina_newsletters/test/dummy/test/fixtures/users.yml` — provides User records for tests. |
| **Dummy app's env** | `engines/maquina_newsletters/test/dummy/config/environments/test.rb` — sets `delivery_method = :test`, `queue_adapter = :test`, ActiveStorage disk service. |
| **Engine's fixtures** | `engines/maquina_newsletters/test/fixtures/maquina_newsletters/*.yml` — provides Newsletter and ExcludedEmail records. |
| **Running tests** | `cd engines/maquina_newsletters && bin/test` — runs in the dummy app's environment. |

**Path convention in tasks below:**
- "**in the engine**" → file at `engines/maquina_newsletters/...`
- "**in the dummy app**" → file at `engines/maquina_newsletters/test/dummy/...`
- "**in deploy.sh**" → file at repo root `deploy.sh`

---

## Knowledge: theming & design system

> The engine **does not** ship a theme. It assumes the host app loads `maquina_components` (CSS variables + Tailwind 4 `@theme` bindings). All view work must use maquina_components partials, helpers, and data-attribute API. Email body views (mailer) intentionally use hardcoded inline CSS — no maquina_components there.

**Component mapping for status badges** (use this everywhere a newsletter status renders):

| Status | maquina_components variant | Theme token |
|---|---|---|
| `draft` | `:secondary` | `--secondary` |
| `approved` / `scheduled` | `:default` | `--primary` |
| `sending` | `:warning` | `--warning` |
| `sent` | `:success` | `--success` |
| `failed` | `:destructive` | `--destructive` |

---

## Knowledge: documentation of gotchas

> **Standing instruction:** After fixing a non-obvious gotcha, record it in `CLAUDE.md` under the `## Gotchas` section. If you spent more than ~5 minutes on something surprising, document it so the next agent (or future you in a context-cleared session) doesn't re-discover it.
>
> **Format:**
> ```
> - **<one-line description>** // T##
> ```
> Example:
> ```
> - **Engine controller tests need `@routes = Engine.routes` in setup** // T05
> ```
>
> **What counts as a gotcha to record:**
> - Non-obvious Rails / engine behavior that bit you
> - A spec ambiguity you had to ask the PM about (with the resolution noted)
> - A tooling quirk (a flag that didn't work, a version constraint that mattered)
> - An upstream gem change that affected us (e.g., a Rails 8 deprecation)
>
> **What does NOT count (don't record):**
> - Standard Rails patterns (`has_many`, `validates`, etc.)
> - Anything already in the spec
> - Trivial fixes you found in <2 minutes

---

## Knowledge: problem resolution protocol

> **Standing rule for when you're stuck.** This is not optional — if you hit a problem, follow this protocol **before** giving up or trying random things.

### If you hit a problem loop, do this:

1. **Stop and diagnose.** Don't keep trying variations. Look at the actual error message, the actual file state, the actual command output. Read carefully.
2. **Reproduce the simplest failing case.** Strip the problem down to the minimum.
3. **Send a message to the PM via intercom** — even if you're not sure what's wrong. Use this format:
   ```
   **Stuck on:** T<id> — <title>
   **What I tried:** <list of commands / edits>
   **Error / symptom:** <paste verbatim, including stack trace if there is one>
   **My best guess at the cause:** <one or two sentences>
   **What I need from you:** <a hint, a code snippet, a direction — whatever you can ask for>
   ```
4. **Wait for the PM's reply.** The PM will either:
   - Diagnose the problem and suggest a fix
   - Tell you to try a different angle
   - Reference the spec or another part of the codebase that resolves the ambiguity
5. **Don't go silent.** If you've been stuck for more than ~5 minutes without a path forward, ping the PM. Silence is the worst option — the PM can't help if they don't know you're stuck.

### Anti-patterns to avoid

- ❌ **Trying 10 random things in a row** hoping one sticks
- ❌ **Editing files hoping the error goes away** without understanding it
- ❌ **Going silent** when stuck — the PM can't read your mind
- ❌ **Re-running the same failed command** without changing anything
- ❌ **Skipping the verify step** to "save time"

### What the PM will do

When you ping a problem, the PM will:
- Read the relevant code (you may not see this — that's fine, the PM is checking)
- Check the spec for the resolution
- Search for similar Rails / engine gotchas
- Suggest a concrete fix or a debug step
- Update CLAUDE.md with the gotcha if it turns out to be reusable knowledge

---

## Phase 0: Engine Skeleton

### T01 — Initialize the engine gem
- **Status:** `[ ]`
- **Depends on:** —
- **Skills:** —
- **Description:** Generate a mountable Rails 8 engine gem using `rails plugin new`. The engine will live in a separate directory at the repo root (or wherever the user prefers).
- **Run:** `rails plugin new engines/maquina_newsletters --mountable --skip-test --database=sqlite3`
- **Files created:** (rails-generated engine structure)
- **Acceptance:** `engines/maquina_newsletters/` exists with `maquina_newsletters.gemspec`, `lib/maquina_newsletters/engine.rb`, `bin/test`, and the standard engine layout.
- **Verify:** `cd engines/maquina_newsletters && bundle install` succeeds.

### T02 — Configure the gemspec
- **Status:** `[ ]`
- **Depends on:** T01
- **Skills:** —
- **Description:** Edit `engines/maquina_newsletters/maquina_newsletters.gemspec`: set summary, description, author, license (MIT), homepage. Add runtime dependencies: `rails >= 8.0`, `action_text`, `active_storage`. Add development dependency on `sqlite3`.
- **Files:** `engines/maquina_newsletters/maquina_newsletters.gemspec`
- **Acceptance:** Gemspec validates with `gem build engines/maquina_newsletters/maquina_newsletters.gemspec` and lists the right dependencies.
- **Verify:** `cd engines/maquina_newsletters && gem build` produces a `.gem` file with no errors.

### T03 — Set up the dummy app's User model
- **Status:** `[ ]`
- **Depends on:** T01
- **Skills:** —
- **Description:** In the dummy app, create `User < ApplicationRecord` with the `scope :active` that excludes `deleted-%` emails (mirrors the production user anonymization contract from spec §6).
- **Files:** `engines/maquina_newsletters/test/dummy/app/models/user.rb`, `engines/maquina_newsletters/test/dummy/db/migrate/001_create_users.rb` (or via `bin/rails g model User email_address:string`)
- **Run:** `cd engines/maquina_newsletters/test/dummy && bin/rails g model User email_address:string && bin/rails db:migrate`
- **Acceptance:** `User.active` returns users whose `email_address` does not start with `deleted-`. Test: `User.create!(email_address: "deleted-x@y.com"); User.create!(email_address: "alive@z.com"); assert_equal ["alive@z.com"], User.active.pluck(:email_address)`.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'puts User.active.pluck(:email_address).inspect'` prints the active users.

### T04 — Mount the engine in the dummy app's routes
- **Status:** `[ ]`
- **Depends on:** T01
- **Skills:** —
- **Description:** In the dummy app, mount the engine at `/backstage/newsletters` for development/testing.
- **Files:** `engines/maquina_newsletters/test/dummy/config/routes.rb`
- **Edit:**
  ```ruby
  Rails.application.routes.draw do
    mount MaquinaNewsletters::Engine => "/backstage/newsletters"
  end
  ```
- **Acceptance:** `bin/rails routes` in the dummy app lists `MaquinaNewsletters::Engine` mounted at `/backstage/newsletters`.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails routes | grep MaquinaNewsletters`.

### T05 — Set up the test baseline
- **Status:** `[ ]`
- **Depends on:** T01, T03
- **Skills:** —
- **Description:** Create a minimal `test/test_helper.rb` and one smoke test that loads without errors. Set the dummy app's test env to use `:test` delivery method and `:test` queue adapter (per spec §13). Run the smoke test to verify the baseline works.
- **Files:** `engines/maquina_newsletters/test/test_helper.rb`, `engines/maquina_newsletters/test/dummy/config/environments/test.rb`
- **Acceptance:** `bin/test` from the engine root runs and passes a single `test_truth` smoke test.
- **Verify:** `cd engines/maquina_newsletters && bin/test` exits 0.

---

## Phase 1: Configuration & Engine

### T06 — Implement the Configuration class
- **Status:** `[ ]`
- **Depends on:** T01
- **Skills:** `rails-simplifier` (run after implementation; Configuration is a value object, simplifier will check for attr_accessor vs custom methods)
- **Description:** Create `MaquinaNewsletters::Configuration` with three attributes (`recipient_model`, `recipient_scope`, `recipient_email_attr`), sensible defaults (`"User"`, `:active`, `:email_address`), and accessors. Include `recipient_class` (constantizes `recipient_model`) and `recipient_relation` (calls `recipient_scope` on the class).
- **Files:** `engines/maquina_newsletters/lib/maquina_newsletters/configuration.rb`
- **Reference:** Spec §2.
- **Acceptance:** `MaquinaNewsletters::Configuration.new.tap { |c| ... }.recipient_class` returns `User`. `recipient_relation` returns `User.active`.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'puts MaquinaNewsletters::Configuration.new.recipient_relation.to_sql'` prints `User.active`'s SQL.

### T07 — Implement the main entry point
- **Status:** `[ ]`
- **Depends on:** T06
- **Skills:** `rails-simplifier` (run after implementation; gem entry point patterns)
- **Description:** Create `lib/maquina_newsletters.rb` with the `MaquinaNewsletters` module, the `configure` block that yields a `Configuration` instance, and reader methods for the configuration. Also wire up autoloading via the gem's standard pattern.
- **Files:** `engines/maquina_newsletters/lib/maquina_newsletters.rb`
- **Reference:** Spec §2.
- **Acceptance:** `MaquinaNewsletters.configure { |c| c.recipient_scope = :active }` mutates the config; `MaquinaNewsletters.recipient_scope` returns `:active`.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'MaquinaNewsletters.configure { |c| c.recipient_email_attr = :foo }; puts MaquinaNewsletters.recipient_email_attr'` prints `foo`.

### T08 — Implement the Engine class
- **Status:** `[ ]`
- **Depends on:** T07
- **Skills:** `rails-simplifier` (run after implementation; engine declaration patterns, isolate_namespace usage)
- **Description:** Fill in `lib/maquina_newsletters/engine.rb` with the `Engine < ::Rails::Engine` declaration, isolate_namespace, autoload paths for `app/{controllers,mailers,models,jobs,views}/`, and a `config.to_prepare` block if needed for runtime setup. The engine must auto-load from the gem's `app/` subdirectories.
- **Files:** `engines/maquina_newsletters/lib/maquina_newsletters/engine.rb`
- **Reference:** Spec §12 (engine directory layout).
- **Acceptance:** `MaquinaNewsletters::Engine.isolated?` returns `true`. Loading the engine doesn't raise.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'puts MaquinaNewsletters::Engine.isolated?; puts Rails.application.railties.map(&:class).inspect'` shows the engine is registered.

---

## Phase 2: Database & Models

### T09 — Create the newsletters migration
- **Status:** `[ ]`
- **Depends on:** T08
- **Skills:** — (migrations are scaffolded; no skill applies)
- **Description:** Generate a migration with the columns from spec §3 (`subject`, `status`, `scheduled_at`, `batch_size`, `recipients_count`, `sent_at`, timestamps). Version: `20260611000002` (newer than the existing `20260611000001` newsletter migration, per spec §12 migration version strategy).
- **Run:** `cd engines/maquina_newsletters && bin/rails generate migration CreateMaquinaNewslettersNewsletters subject:string status:string scheduled_at:datetime batch_size:integer recipients_count:integer sent_at:datetime` then edit the file to set the version and defaults.
- **Files:** `engines/maquina_newsletters/db/migrate/20260611000002_create_maquina_newsletters_newsletters.rb`
- **Reference:** Spec §3.
- **Acceptance:** `bin/rails db:migrate` creates the table with the right columns and defaults (`status` default `"draft"`, `batch_size` default `0`).
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails db:migrate && bin/rails db:rollback STEP=10` (and back) shows the migration works idempotently.

### T10 — Create the excluded_emails migration
- **Status:** `[ ]`
- **Depends on:** T09
- **Skills:** — (migrations are scaffolded; no skill applies)
- **Description:** Generate a migration for `maquina_newsletters_excluded_emails` with columns from spec §3 (`email` string not null, timestamps). Add a unique index on `email`. Version: `20260611000003`.
- **Files:** `engines/maquina_newsletters/db/migrate/20260611000003_create_maquina_newsletters_excluded_emails.rb`
- **Reference:** Spec §3.
- **Acceptance:** Table exists with unique index on `email`.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails db:migrate` succeeds. `bin/rails db` shows the table.

### T11 — Implement the Newsletter model
- **Status:** `[ ]`
- **Depends on:** T09
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::Newsletter < ApplicationRecord` per spec §3. Includes: `self.table_name`, `STATUSES` constant, validations (`subject` presence + max 254, `status` inclusion, `batch_size` non-negative), `has_rich_text :body`, status predicates (`draft?`, `approved?`, `scheduled?`, `sending?`, `sent?`, `failed?`), and state transition methods (`approve!`, `schedule!`, `unschedule!`, `back_to_draft!`, `start_sending!`, `mark_sent!`, `mark_failed!`).
- **Files:** `engines/maquina_newsletters/app/models/maquina_newsletters/newsletter.rb`
- **Reference:** Spec §3, §4.
- > **Sidecar E1/E3:** (E3) `back_to_draft!` resets `batch_size` to `0`, **not** `nil` — the column is `NOT NULL` (the §3 HTML shows `nil`, which would raise; the implemented model is already correct — keep `0`). (E1) `schedule!` currently accepts a **past** `scheduled_at`, which fires immediately. Decide explicitly: add a future-date guard, or document "past = send now" as intended behavior. Don't leave it implicit.
- **Acceptance:** All validations work, state predicates return correct booleans, state transitions update `status` (and `scheduled_at` / `batch_size` for `schedule!`). `back_to_draft!` never violates the `batch_size` NOT NULL constraint.
- **Verify:** Write a one-off test in `bin/rails runner`: `n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "y"); n.approve!; puts n.approved?; puts n.status` prints `true` and `approved`.

### T12 — Implement the ExcludedEmail model
- **Status:** `[ ]`
- **Depends on:** T10
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::ExcludedEmail < ApplicationRecord` per spec §3. Includes: `self.table_name`, `validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: { case_sensitive: false }`, and a `before_validation` callback that normalizes to `email.to_s.strip.downcase.presence`.
- **Files:** `engines/maquina_newsletters/app/models/maquina_newsletters/excluded_email.rb`
- **Reference:** Spec §3, §6.
- > **Sidecar E2 (optional):** the exclusion list is console-only in v1 (acceptable). If cheap, add rake tasks `maquina_newsletters:exclude[email]` / `:unexclude[email]` to avoid opening a console. Not required for v1.
- **Acceptance:** `MaquinaNewsletters::ExcludedEmail.create!(email: "  Foo@BAR.com  ").email == "foo@bar.com"`. Case-insensitive uniqueness works (creating two with different cases raises).
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'r = MaquinaNewsletters::ExcludedEmail.create!(email: "  Foo@BAR.com  "); puts r.email'` prints `foo@bar.com`.

### T13 — Add ActionText to Newsletter
- **Status:** `[ ]`
- **Depends on:** T11
- **Skills:** — (ActionText installation is a generator + migration; no skill applies)
- **Description:** Verify ActionText is wired up on `Newsletter` (already covered in T11 with `has_rich_text :body`). Install ActionText migrations if not already present in the dummy app.
- **Run:** `cd engines/maquina_newsletters/test/dummy && bin/rails action_text:install` (if not already run). Then `bin/rails db:migrate`.
- **Files:** `engines/maquina_newsletters/test/dummy/db/migrate/*_create_action_text_tables.rb` (generated)
- **Acceptance:** `n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>hi</h1>"); n.body.to_s.include?("hi")` is true. `action_text_rich_texts` table exists.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>hi</h1>"); puts n.body.to_s'` prints the body.

### T14 — Implement `resolved_recipients`
- **Status:** `[ ]`
- **Depends on:** T11, T12
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Add a `resolved_recipients` method to `Newsletter` per spec §6: queries the configured recipient class + scope, plucks the configured email attribute, then subtracts the lowercase + deduped exclusion list. Returns an array of downcased, unique emails.
- **Files:** `engines/maquina_newsletters/app/models/maquina_newsletters/newsletter.rb` (extend)
- **Reference:** Spec §6 (Resolution pipeline code).
- > **Sidecar C1:** the list MUST have a **stable order** (`.order(attr)` before `pluck`, or sort the result). Without it, the per-batch re-query in §8 can double-send or skip recipients across day-apart batch jobs. The currently-implemented method is unordered — add ordering here. Also note: §13's example test calls this privately (`n.send(:resolved_recipients)`); the method is **public** — keep it public (Sidecar D).
- **Acceptance:** Given fixtures of users (alice, bob, deleted-x) and an excluded email (alice), `n.send(:resolved_recipients) == ["bob@example.com"]`. Output is downcased and unique.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'n = MaquinaNewsletters::Newsletter.new; p n.send(:resolved_recipients)'` prints the array of active, non-excluded emails.

---

## Phase 3: Mailer & Email Rendering

### T15 — Implement the engine's ApplicationMailer
- **Status:** `[ ]`
- **Depends on:** T08
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::ApplicationMailer < ::ApplicationMailer` per spec §7. The class is empty (no defaults override) — it inherits the host's layout, `from`, etc. This is the bridge between the engine and the host's mailer config.
- **Files:** `engines/maquina_newsletters/app/mailers/maquina_newsletters/application_mailer.rb`
- **Reference:** Spec §7 (Mailer hierarchy).
- **Acceptance:** `MaquinaNewsletters::ApplicationMailer.ancestors.include?(::ApplicationMailer)` is true.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'puts MaquinaNewsletters::ApplicationMailer.ancestors.first(3).inspect'`.

### T16 — Implement NewsletterMailer
- **Status:** `[ ]`
- **Depends on:** T15
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::NewsletterMailer < ApplicationMailer` with a single action `issue(newsletter, recipient_email)` that assigns `@newsletter` and calls `mail(to: recipient_email, subject: newsletter.subject)`. No cid: rewrite, no image handling — the views do that.
- **Files:** `engines/maquina_newsletters/app/mailers/maquina_newsletters/newsletter_mailer.rb`
- **Reference:** Spec §7.
- **Acceptance:** `MaquinaNewsletters::NewsletterMailer.issue(n, "x@y.com")` returns an `ActionMailer::MessageDelivery` with subject `n.subject` and to `x@y.com`.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'n = MaquinaNewsletters::Newsletter.create!(subject: "hi"); m = MaquinaNewsletters::NewsletterMailer.issue(n, "x@y.com"); puts m.subject; puts m.to_addrs'` prints `hi` and `["x@y.com"]`.

### T17 — Create the mailer views (HTML + text)
- **Status:** `[ ]`
- **Depends on:** T16
- **Skills:** — (N/A: `maquina-ui-standards` does **not** apply to mailer views — email clients don't support CSS custom properties. Use hardcoded inline CSS only. `rails-simplifier` doesn't apply to ERB views. `better-stimulus` doesn't apply since no Stimulus in v1 mailer views.)
- **Description:** Create `issue.html.erb` and `issue.text.erb` per spec §7. The HTML view wraps `@newsletter.body` in `<div class="mn-body">` and includes a `<style>` block with the image-constraining CSS (`max-width: 100% !important; height: auto !important; display: block; border-radius: 4px;`). The text view uses `@newsletter.body.to_plain_text`. **No maquina_components here** — email clients don't support CSS variables.
- **Files:** `engines/maquina_newsletters/app/views/maquina_newsletters/newsletter_mailer/issue.html.erb`, `.../issue.text.erb`
- **Reference:** Spec §7 (Image size constraints).
- **Acceptance:** The HTML part contains the body and the `max-width: 100%` style. The text part contains the plain-text version of the body.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner 'n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "<h1>Hello</h1>"); m = MaquinaNewsletters::NewsletterMailer.issue(n, "a@b.com").message; puts m.html_part.body; puts "---"; puts m.text_part.body'`.

---

## Phase 4: Routes, Auth & Controllers

### T18 — Define engine routes
- **Status:** `[x]`
- **Depends on:** T08
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `config/routes.rb` per spec §10 (Routes code). `resources :newsletters` with member routes for `test_send`, `approve`, `schedule`, `unschedule`, `back_to_draft`, `send_now`. Collection route for `preview`. Root to `newsletters#index`.
- **Files:** `engines/maquina_newsletters/config/routes.rb`
- **Reference:** Spec §10.
- > **Sidecar B (REOPEN — `[x]` is not done):** preview is specified three contradictory ways and the live route (`collection get :preview` → `newsletters#preview`) disagrees with the routing test (which asserts `previews#show`). Change `preview` to a **member route → `previews#show`**: `member { get :preview, to: "previews#show" }`, and drop the collection `:preview`. This aligns routes.rb, the routing test, T23 (`PreviewsController#show`), and T28 (`previews/show.html.erb`). Re-verify the routing test goes green after the change.
- **Acceptance:** `bin/rails routes -g maquina_newsletters` in the dummy app lists all the expected routes.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails routes | grep -E "newsletters|backstage" | head -20`.

### T19 — Implement ApplicationController (BackstageController integration)
- **Status:** `[ ]`
- **Depends on:** T18
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::ApplicationController < ::BackstageController` (the existing BackstageController that deploy.sh injects). Add `http_basic_authenticate_or_request_with` with `name: ENV.fetch("BACKSTAGE_USER"), password: ENV.fetch("BACKSTAGE_PASSWORD")`. If `BackstageController` is not present in the dummy app, create a stub: `class BackstageController < ActionController::Base; end`.
- **Files:** `engines/maquina_newsletters/app/controllers/maquina_newsletters/application_controller.rb`, `engines/maquina_newsletters/test/dummy/app/controllers/backstage_controller.rb` (stub if needed)
- **Reference:** Spec §11.
- **Acceptance:** Hitting any engine route without Basic Auth returns 401. Hitting it with the right credentials returns 200/302.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && BACKSTAGE_USER=t BACKSTAGE_PASSWORD=t bin/rails runner 'puts MaquinaNewsletters::ApplicationController.ancestors.first(3).inspect'`.

### T20 — Implement NewslettersController (CRUD)
- **Status:** `[ ]`
- **Depends on:** T19
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::NewslettersController < ApplicationController` with CRUD actions: `index` (paginated, filterable by status, sorted desc by created_at), `new`, `create`, `edit`, `update`, `show`, `destroy`. All actions scoped to `MaquinaNewsletters::Newsletter`.
- **Files:** `engines/maquina_newsletters/app/controllers/maquina_newsletters/newsletters_controller.rb`
- **Reference:** Spec §10 (UI Screens — Index, New/Edit, Show).
- **Acceptance:** All 7 CRUD actions render or redirect as expected. Index paginates 25 per page. Filter by status works.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && BACKSTAGE_USER=t BACKSTAGE_PASSWORD=t bin/rails runner 'puts MaquinaNewsletters::NewslettersController.action_methods.to_a.sort.inspect'`.

### T21 — Add state transition actions
- **Status:** `[ ]`
- **Depends on:** T20
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Add the 6 state transition member actions: `approve`, `schedule`, `unschedule`, `back_to_draft`, `send_now`, plus a helper method `set_status_or_redirect` that calls the right `Newsletter` method and redirects. Per spec §10 (Routes).
- **Files:** `engines/maquina_newsletters/app/controllers/maquina_newsletters/newsletters_controller.rb` (extend)
- **Reference:** Spec §4, §10.
- **Acceptance:** `patch /newsletters/:id/approve` on a draft transitions to approved and redirects to show. Same for the others.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && BACKSTAGE_USER=t BACKSTAGE_PASSWORD=t bin/rails runner 'n = MaquinaNewsletters::Newsletter.create!(subject: "x", body: "y"); n.approve!; puts n.approved?'`.

### T22 — Add test_send action
- **Status:** `[ ]`
- **Depends on:** T20
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Add `test_send` member action. Per spec §9: only allowed on `draft` (return 404 otherwise). Renders and delivers the email via `NewsletterMailer.issue(newsletter, params[:test_email]).deliver_now`. Does not change state. Does not count in `recipients_count`. Returns 422 on bad email.
- **Files:** `engines/maquina_newsletters/app/controllers/maquina_newsletters/newsletters_controller.rb` (extend)
- **Reference:** Spec §9.
- **Acceptance:** `post /newsletters/:id/test_send` on a draft with `test_email: "x@y.com"` delivers one email to `x@y.com` and does not change status.
- **Verify:** Smoke test in the dummy app runner (full assertion goes into the test suite in T39).

### T23 — Create PreviewsController
- **Status:** `[ ]`
- **Depends on:** T17, T19
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::PreviewsController < ApplicationController` with a `show` action that renders the same views the mailer uses. Used as the iframe `src` in the Show view. Auth-protected like the rest. Per spec §10 (Preview section).
- **Files:** `engines/maquina_newsletters/app/controllers/maquina_newsletters/previews_controller.rb`
- **Reference:** Spec §10.
- > **Sidecar B:** this controller is the target of the **member** route `get :preview, to: "previews#show"` (see T18). Load the newsletter via `params[:id]` (the member id), not a query string. Path is `/newsletters/:id/preview`.
- **Acceptance:** `get /backstage/newsletters/newsletters/:id/preview` (on the mounted engine path) returns 200 with the email's HTML body rendered.
- **Verify:** Smoke test in the dummy app runner.

---

## Phase 5: UI Views (Hotwire + maquina_components)

> **Skills first:** Before starting any task in this phase, load `maquina-ui-standards`. Reference its `component-catalog.md`, `helpers-reference.md`, and `form-patterns.md`. Run `spec-checklist.md` on each view.

### T24 — Set up the engine layout
- **Status:** `[ ]`
- **Depends on:** T20
- **Skills:** `maquina-ui-standards` (load first)
- **Description:** Create `engines/maquina_newsletters/app/views/layouts/maquina_newsletters/application.html.erb`. Uses the host app's layout (no separate chrome). Includes a sidebar item for "Newsletters" with the `icon_for :mail` icon. The layout uses maquina_components Sidebar conventions.
- **Files:** `engines/maquina_newsletters/app/views/layouts/maquina_newsletters/application.html.erb`
- **Reference:** Spec §5 (Layout dimensions), §10 (Engine layout).
- **Acceptance:** All engine views render under the layout with the sidebar item visible.
- **Verify:** Visit any engine page in the dummy app's browser at `http://localhost:3000/backstage/newsletters/newsletters`.

### T25 — Build the index view
- **Status:** `[ ]`
- **Depends on:** T24
- **Skills:** `maquina-ui-standards` (load first; run `spec-checklist.md` after)
- **Description:** Create `newsletters/index.html.erb` per spec §10 (Index). Components: `Card` with header containing the title and "New newsletter" primary button, `toggle_group_simple` for status filter pills, `simple_table` for the list, `empty_state` for the empty case, `pagination_nav` for pagy. **Status column uses Badge partials** with the variant mapping from spec §4.
- **Files:** `engines/maquina_newsletters/app/views/maquina_newsletters/newsletters/index.html.erb`
- **Reference:** Spec §5 (Status badges), §10 (Index).
- **Acceptance:** Renders a list with status badges, filter pills, and pagination. Empty state shows when no records.
- **Verify:** `curl -u t:t http://localhost:3000/backstage/newsletters/newsletters` (with at least one newsletter fixture) shows the page.

### T26 — Build the new/edit form
- **Status:** `[ ]`
- **Depends on:** T24
- **Skills:** `maquina-ui-standards` (load first)
- **Description:** Create `newsletters/new.html.erb` and `newsletters/edit.html.erb` (both render `_form.html.erb`). The form has: subject input (`f.text_field :subject, data: { component: "input" }, required: true, maxlength: 254, autocomplete: "off"`), Trix body (`f.rich_text_area :body`), and submit buttons ("Save as draft" primary, "Save and approve" secondary on draft, "Cancel" link). Inline errors per the maquina-ui-standards pattern. Test send card on draft only.
- **Files:** `engines/maquina_newsletters/app/views/maquina_newsletters/newsletters/{new,edit,_form}.html.erb`
- **Reference:** Spec §5 (Form fields example), §10 (New/Edit).
- **Acceptance:** Form submits, validates, saves, redirects. Trix editor renders with image upload.
- **Verify:** Visit `/backstage/newsletters/newsletters/new` in the browser. Submit a test draft.

### T27 — Build the show view
- **Status:** `[ ]`
- **Depends on:** T24
- **Skills:** `maquina-ui-standards` (load first)
- **Description:** Create `newsletters/show.html.erb` per spec §10 (Show). Components: header Card (status badge, subject, metadata row), preview iframe Card (sandboxed, 600px), action buttons row (context-sensitive per state from the table in spec §10), schedule form Card (Date Picker for `scheduled_at`, integer input for `batch_size`, submit on approved only).
- **Files:** `engines/maquina_newsletters/app/views/maquina_newsletters/newsletters/show.html.erb`, `engines/maquina_newsletters/app/views/maquina_newsletters/newsletters/_actions.html.erb` (partial)
- **Reference:** Spec §5, §10.
- **Acceptance:** All four sections render. Action buttons match the spec's per-state table. Schedule form appears only on approved.
- **Verify:** Visit a show page for each status; verify action buttons match.

### T28 — Build the preview iframe view
- **Status:** `[ ]`
- **Depends on:** T23
- **Skills:** —
- **Description:** Create `previews/show.html.erb` that renders the same email body the mailer would send (via the same `issue.html.erb` view), with a fake `to:` address and no layout. This is the iframe `src` for the Show view.
- **Files:** `engines/maquina_newsletters/app/views/maquina_newsletters/previews/show.html.erb`
- **Reference:** Spec §10 (Preview).
- **Acceptance:** Iframe loads and shows the rendered email body.
- **Verify:** Open a show page; the iframe loads the preview.

---

## Phase 6: Scheduling & Batching

### T29 — Create the SendBatchJob
- **Status:** `[ ]`
- **Depends on:** T11, T14
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create `MaquinaNewsletters::SendBatchJob < ApplicationJob`. `perform(newsletter_id, batch_index)` re-queries recipients, slices into batches, delivers the current batch's emails via `NewsletterMailer.issue(...).deliver_now`, and enqueues the next batch with `set(wait: 1.day)` if more remain. Marks the newsletter sent if no more batches. Per spec §8 (Pattern B).
- **Files:** `engines/maquina_newsletters/app/jobs/maquina_newsletters/send_batch_job.rb`
- **Reference:** Spec §8.
- > **Sidecar A1/A2/A3/A4/C3 — this is the central fix-up; the §8 reference code is incomplete.** Implement ALL of:
>   - **A1:** batch index `0` performs the `scheduled → sending` transition — `newsletter.start_sending! if batch_index.zero? && newsletter.scheduled?`. Nothing else calls it; without this the record never leaves `scheduled`.
>   - **A3:** set `recipients_count` from the resolved list size at batch 0 (alongside `start_sending!`).
>   - **A4:** treat `batch_size == 0` as a **single batch containing every recipient** in THIS job — do not build a separate all-at-once path. (See revised T30/T31.)
>   - **A2:** rescue terminal errors → `newsletter.mark_failed!`, then re-raise so Solid Queue/Mission Control records it. Leave transient retries to `retry_on` above this rescue.
>   - **C3:** isolate per-recipient `deliver_now` in a `rescue` so one bad address doesn't re-send to earlier recipients on retry; only escalate to `mark_failed!` if the whole batch is unrecoverable.
>   - Depends on T14's **stable ordering** (Sidecar C1), or batch slicing is non-deterministic.
- **Acceptance:** With 3 users and batch_size=1, calling `perform_now(newsletter.id, 0)` transitions the newsletter to `sending`, sets `recipients_count = 3`, delivers 1 email, and enqueues `SendBatchJob` with `args: [id, 1], wait: 1.day`. Calling `perform_now(id, 2)` (last batch) delivers 1 email and marks the newsletter sent. With batch_size=0, `perform_now(id, 0)` delivers to all 3 and marks sent. A raised mailer error transitions the newsletter to `failed`.
- **Verify:** Smoke test in dummy app runner with real fixtures.

### T30 — ~~Create the MarkSentIfCompleteJob~~ (CANCELLED per Sidecar A4)
- **Status:** `[-]` (cancelled — do not implement)
- **Depends on:** —
- **Skills:** —
- > **Sidecar A4:** Pattern A (all-at-once via a queue-watching completion job) is **unimplementable as specified** — with no per-recipient tracking and only job-level visibility, there is no reliable signal that all `deliver_later` jobs finished. **Do not create `MarkSentIfCompleteJob`.** Instead, `batch_size == 0` is handled inside `SendBatchJob` as a single batch containing every recipient (see T29 A4). This task is retained as a number-stable placeholder so downstream task IDs don't shift; it produces no code.
- **Description:** No work. Skip. (Original intent: a completion-watcher job for the all-at-once path — removed.)
- **Acceptance:** No `mark_sent_if_complete_job.rb` exists in the engine; `batch_size = 0` is covered by `SendBatchJob` (T29) and the job test (T39).
- **Verify:** `grep -r MarkSentIfComplete engines/maquina_newsletters` returns nothing.

### T31 — Implement the scheduler
- **Status:** `[ ]`
- **Depends on:** T29
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Create a `MaquinaNewsletters::Scheduler` (or service object) that, given a newsletter transitioning to `sending`, enqueues `SendBatchJob` with `set(wait_until: scheduled_at).perform_later(newsletter.id, 0)`. **One code path for both `batch_size = 0` and `batch_size > 0`** — `SendBatchJob` itself decides the slice size.
- **Files:** `engines/maquina_newsletters/app/services/maquina_newsletters/scheduler.rb` (or wherever fits the project conventions)
- **Reference:** Spec §8.
- > **Sidecar A4:** the old two-branch design (Pattern A vs B) is gone. Do **not** enqueue per-recipient `deliver_later` jobs or `MarkSentIfCompleteJob`. Always enqueue `SendBatchJob(id, 0)`. The `scheduled → sending` transition and `recipients_count` are set **inside** batch 0 (Sidecar A1/A3, T29), so the scheduler does not flip status itself unless you decide to centralize it here — pick one place and be consistent with T32.
- **Acceptance:** `Scheduler.call(newsletter)` enqueues `SendBatchJob` with `args: [id, 0]` and `wait_until = scheduled_at`, for any `batch_size` (including 0). No per-recipient jobs are enqueued at schedule time.
- **Verify:** Smoke test in dummy app runner.

### T32 — Wire state transitions to enqueue jobs
- **Status:** `[ ]`
- **Depends on:** T31
- **Skills:** `rails-simplifier` (run after implementation)
- **Description:** Hook the scheduler into the `Newsletter#start_sending!` method (or override the transition) so that whenever a newsletter transitions to `sending` (via `send_now!`, scheduled_at firing, or directly), the scheduler runs and enqueues jobs. Use an `after_update_commit` callback to avoid race conditions.
- **Files:** `engines/maquina_newsletters/app/models/maquina_newsletters/newsletter.rb` (extend)
- **Reference:** Spec §4 (State machine), §8.
- > **Sidecar A1 — CONFLICT, resolve deliberately.** Sidecar A1 has `SendBatchJob` batch 0 call `start_sending!`. If `start_sending!` *also* enqueues `SendBatchJob` (via this task's `after_update_commit`), you get an **enqueue loop** (job → `start_sending!` → enqueues another job → …). Pick ONE trigger point:
>   - **(recommended)** the controller `send_now` action / scheduled fire calls `Scheduler.call` directly to enqueue `SendBatchJob(id, 0)`; the job then calls `start_sending!` purely as a state write (no callback enqueue). Then this task is just "wire the controller action to the scheduler," not a model callback.
>   - or, keep the model callback and have batch 0 **not** call `start_sending!` (the callback already moved it to `sending` before the job runs). Do not do both.
- **Acceptance:** A transition to `sending` enqueues exactly **one** `SendBatchJob(id, 0)` — no loop, no duplicate enqueue. `n.schedule!(at: 1.day.from_now, batch_size: 50)` then triggering the send enqueues the first batch with `wait_until = scheduled_at`.
- **Verify:** Smoke test in dummy app runner; assert `enqueued_jobs` contains exactly one `SendBatchJob` after triggering a send.

---

## Phase 7: Test Suite (minitest + fixtures, no mocks/stubs)

> **Critical principle (per spec §13):** No mocks, no stubs. Real DB, real mailer (captures into `ActionMailer::Base.deliveries`), real jobs (via `:test` queue adapter), real ActiveStorage on disk, real time (via `travel_to`/`travel`).

### T33 — Set up the test_helper.rb
- **Status:** `[ ]`
- **Depends on:** T05
- **Skills:** — (test helper is mostly boilerplate includes)
- **Description:** Create `test/test_helper.rb` that requires the dummy app's environment, sets up fixtures paths, includes `ActiveJob::TestHelper` and `ActiveSupport::Testing::TimeHelpers`. Per spec §13 (Test environment configuration).
- **Files:** `engines/maquina_newsletters/test/test_helper.rb`
- **Reference:** Spec §13.
- **Acceptance:** `bin/test` from the engine root runs a smoke test successfully.
- **Verify:** `cd engines/maquina_newsletters && bin/test` exits 0.

### T34 — Configure the dummy app's test environment
- **Status:** `[ ]`
- **Depends on:** T33
- **Skills:** — (env config; no skill applies)
- **Description:** Edit `engines/maquina_newsletters/test/dummy/config/environments/test.rb` per spec §13: `delivery_method = :test`, `queue_adapter = :test`, ActiveStorage disk service, default URL options for mailer. Per spec §13.
- **Files:** `engines/maquina_newsletters/test/dummy/config/environments/test.rb`
- **Reference:** Spec §13 (Test environment configuration).
- **Acceptance:** Running tests in the engine uses these settings.
- **Verify:** `cd engines/maquina_newsletters/test/dummy && bin/rails runner -e test 'puts ActionMailer::Base.delivery_method'` prints `:test`.

### T35 — Create fixtures
- **Status:** `[ ]`
- **Depends on:** T33
- **Skills:** — (fixtures are YAML; no skill applies)
- **Description:** Create all fixtures per spec §13. Files: `test/fixtures/maquina_newsletters/newsletters.yml` (draft, approved, scheduled, sent), `test/fixtures/maquina_newsletters/excluded_emails.yml` (leaver, competitor), `test/dummy/test/fixtures/users.yml` (alice, bob, carol, deleted_user). ERB allowed for dynamic values.
- **Files:** `engines/maquina_newsletters/test/fixtures/maquina_newsletters/{newsletters,excluded_emails}.yml`, `engines/maquina_newsletters/test/dummy/test/fixtures/users.yml`
- **Reference:** Spec §13 (Fixtures).
- **Acceptance:** `bin/test` can reference `newsletters(:draft_newsletter)`, `maquina_newsletters_excluded_emails(:leaver)`, `users(:alice)`.
- **Verify:** `cd engines/maquina_newsletters && bin/rails runner -e test 'puts MaquinaNewsletters::Newsletter.count'` (after fixtures load) shows the expected count.

### T36 — Write model tests
- **Status:** `[ ]`
- **Depends on:** T35
- **Skills:** `rails-simplifier` (after writing tests, run simplifier over the test files; patterns like setup blocks, fixture references, and assertion style are common simplifier targets)
- **Description:** Write `test/models/maquina_newsletters/newsletter_test.rb` and `.../excluded_email_test.rb` per spec §13. Tests: validations, status predicates, state transitions (approve, schedule, unschedule, back_to_draft), `resolved_recipients` (excludes excluded emails, downcases, dedupes, skips `deleted-%`).
- **Files:** `engines/maquina_newsletters/test/models/maquina_newsletters/{newsletter,excluded_email}_test.rb`
- **Reference:** Spec §13 (Model tests, ExcludedEmail model tests).
- > **Sidecar D:** the §13 example tests have bugs — don't copy verbatim. (1) Call `resolved_recipients` **publicly** (`n.resolved_recipients`), not `n.send(:...)`. (2) The "sent is terminal" example asserts `assert_not_respond_to ..., :duplicate!` — a **tautology** (nothing responds to `duplicate!`); instead assert there is no transition method that moves a record *out of* `sent`. Add coverage the spec lacks: `resolved_recipients` returns a **stably ordered** array (Sidecar C1).
- **Acceptance:** `bin/test test/models` passes all model tests.
- **Verify:** `cd engines/maquina_newsletters && bin/test test/models` exits 0.

### T37 — Write mailer tests
- **Status:** `[ ]`
- **Depends on:** T17, T35
- **Skills:** `rails-simplifier` (after writing tests, run simplifier; `ActionMailer::TestCase` patterns, `assert_emails` / `ActionMailer::Base.deliveries` usage are common simplifier targets)
- **Description:** Write `test/mailers/maquina_newsletters/newsletter_mailer_test.rb` per spec §13. Uses `ActionMailer::TestCase`. Asserts: subject, to, from (inherited from host), mime_type is `multipart/alternative`, html_part contains body, text_part contains plain text, image constraints present in HTML.
- **Files:** `engines/maquina_newsletters/test/mailers/maquina_newsletters/newsletter_mailer_test.rb`
- **Reference:** Spec §13 (Mailer tests).
- **Acceptance:** `bin/test test/mailers` passes.
- **Verify:** `cd engines/maquina_newsletters && bin/test test/mailers` exits 0.

### T38 — Write controller tests
- **Status:** `[ ]`
- **Depends on:** T22, T35
- **Skills:** `rails-simplifier` (after writing tests, run simplifier; integration test patterns, `http_basic_auth` usage, `assert_difference` style are common simplifier targets)
- **Description:** Write `test/controllers/maquina_newsletters/newsletters_controller_test.rb` per spec §13. Uses `ActionDispatch::IntegrationTest`. Tests: index, approve, test_send (delivers to test address, doesn't change state), non-draft test_send returns 404. Use `http_basic_auth` for auth.
- **Files:** `engines/maquina_newsletters/test/controllers/maquina_newsletters/newsletters_controller_test.rb`
- **Reference:** Spec §13 (Controller tests).
- > **Sidecar D:** `http_basic_auth username:, password:` (used in §13) is **not a real Rails test helper** — it won't run. Build the header instead: `headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("test", "test") }`. Also recall (Sidecar B) the route helper is `preview_newsletter_path(id)` (member), not a collection path.
- **Acceptance:** `bin/test test/controllers` passes.
- **Verify:** `cd engines/maquina_newsletters && bin/test test/controllers` exits 0.

### T39 — Write job tests
- **Status:** `[ ]`
- **Depends on:** T29, T35 (T30 dependency removed — see Sidecar A4)
- **Skills:** `rails-simplifier` (after writing tests, run simplifier; `ActiveJob::TestCase` patterns, `assert_enqueued_with` usage, `perform_enqueued_jobs` style are common simplifier targets)
- **Description:** Write `test/jobs/maquina_newsletters/send_batch_job_test.rb` per spec §13. Uses `ActiveJob::TestCase`. Tests: first batch delivers to `batch_size` recipients, intermediate batch enqueues next with `wait: 1.day`, final batch marks newsletter sent. Use `assert_enqueued_with` for the wait assertion.
- **Files:** `engines/maquina_newsletters/test/jobs/maquina_newsletters/send_batch_job_test.rb`
- **Reference:** Spec §13 (Job tests).
- > **Sidecar D + A:** the §13 `at: -> { (Time.current + 1.day).within(5.seconds) }` example **won't run** — `Time#within` doesn't exist. Assert against a time range, or drop `at:` and check the enqueued job's `scheduled_at` separately. Add the cases the §8 reference code missed: batch 0 moves the newsletter to **`sending`** and sets **`recipients_count`** (A1/A3); a raised mailer error moves it to **`failed`** (A2); **`batch_size = 0`** sends to everyone in one batch and marks sent — no `MarkSentIfCompleteJob` exists (A4). No test should reference the deleted T30 job.
- **Acceptance:** `bin/test test/jobs` passes.
- **Verify:** `cd engines/maquina_newsletters && bin/test test/jobs` exits 0.

### T40 — Write integration tests
- **Status:** `[ ]`
- **Depends on:** T35
- **Skills:** `rails-simplifier` (after writing tests, run simplifier; integration test patterns, `travel_to`/`travel` usage, end-to-end flow assertions are common simplifier targets)
- **Description:** Write `test/integration/maquina_newsletters/newsletter_flow_test.rb` per spec §13. End-to-end test: draft → approve (HTTP) → schedule (HTTP with scheduled_at + batch_size) → time passes (travel) → scheduler fires (perform_enqueued_jobs with `only: SendBatchJob`) → newsletter transitions to sent. Uses real users fixture for recipient resolution.
- **Files:** `engines/maquina_newsletters/test/integration/maquina_newsletters/newsletter_flow_test.rb`
- **Reference:** Spec §13 (Integration tests).
- > **Sidecar A1/B/D:** the flow should now assert the record actually passes **through `sending`** (not scheduled → sent), since batch 0 calls `start_sending!`. Use the real auth header (Sidecar D, not `http_basic_auth`) and the member `preview` path (Sidecar B) if the flow touches preview.
- **Acceptance:** `bin/test test/integration` passes the full flow.
- **Verify:** `cd engines/maquina_newsletters && bin/test test/integration` exits 0.

### T41 — Run the full test suite
- **Status:** `[ ]`
- **Depends on:** T36, T37, T38, T39, T40
- **Skills:** `rails-simplifier` (this is a full-suite verification pass; if any test fails, the issue often reveals a non-idiomatic pattern that simplifier can flag)
- **Description:** Run the entire test suite. All tests across all layers should pass. If any fail, fix and re-run. After success, run `rails-simplifier` over the entire engine to catch any idiomatic issues.
- **Run:** `cd engines/maquina_newsletters && bin/test`
- **Acceptance:** All tests pass. No warnings. Suite completes in < 60 seconds.
- **Verify:** `cd engines/maquina_newsletters && bin/test` exits 0 with all green.

---

## Phase 8: Deployment & Documentation

### T42 — Write the engine README
- **Status:** `[ ]`
- **Depends on:** T32
- **Skills:** — (documentation; no skill applies)
- **Description:** Write `engines/maquina_newsletters/README.md`. Sections: Overview, Installation (add to Gemfile, run installer, mount in routes, set BACKSTAGE_USER/PASSWORD), Configuration (initializer options with defaults), Usage (open `/backstage/newsletters`), State Machine (table from spec §4), Testing (`bin/test`), Deployment (notes for the deploy wrapper — how this engine gets vendored).
- **Files:** `engines/maquina_newsletters/README.md`
- **Acceptance:** README is comprehensive, accurate, and helps a new developer install + use the engine.
- **Verify:** Read the README; mentally walk through installation on a fresh Rails app.

### T43 — Document the migration version strategy
- **Status:** `[ ]`
- **Depends on:** T09, T10
- **Skills:** — (documentation; no skill applies)
- **Description:** Document the migration version strategy from spec §12 in a way that integrates with the deploy.sh preflight check. The engine README should reference the deploy.sh preflight (which qwen will spec). The migration filenames should be hardcoded but documented as needing a bump when upstream `db/schema.rb` version exceeds them.
- **Files:** `engines/maquina_newsletters/README.md` (extend), `engines/maquina_newsletters/DEPLOY.md` (new)
- **Reference:** Spec §12 (Migration version strategy), §14 (Risks table).
- **Acceptance:** A README section explains when to bump migration versions, with a link to the deploy.sh preflight check.
- **Verify:** Read the DEPLOY.md; the strategy is unambiguous.

### T44 — Final pass with rails-simplifier
- **Status:** `[ ]`
- **Depends on:** T41
- **Skills:** `rails-simplifier` (REQUIRED)
- **Description:** Run `rails-simplifier` over every model and controller in the engine. Apply any non-breaking suggestions. Re-run the test suite to verify nothing broke.
- **Run:** Apply `rails-simplifier` to: `app/models/maquina_newsletters/*.rb`, `app/controllers/maquina_newsletters/*.rb`, `app/jobs/maquina_newsletters/*.rb`, `app/mailers/maquina_newsletters/*.rb`.
- **Acceptance:** Simplifier applied. Tests still green.
- **Verify:** `cd engines/maquina_newsletters && bin/test` exits 0.

### T45 — Final pass with maquina-ui-standards checklist
- **Status:** `[ ]`
- **Depends on:** T44
- **Skills:** `maquina-ui-standards` (REQUIRED)
- **Description:** Run the spec-checklist (`references/spec-checklist.md` from maquina-ui-standards) over every view in the engine. Apply any non-breaking suggestions. Re-run tests.
- **Run:** Apply `maquina-ui-standards` spec-checklist.md to: `app/views/maquina_newsletters/**/*.html.erb`.
- **Acceptance:** Every view passes the checklist (inline errors, accessible form fields, status badge variants, empty state handled, semantic HTML, etc.).
- **Verify:** `cd engines/maquina_newsletters && bin/test` exits 0.

---

## Completion

When all 45 tasks are checked off and the full test suite is green, the engine is v1-complete. Move it to its own git repo, vendor it into the `recuerd0-deploy` repo's `engines/maquina_newsletters/` directory, and have `deploy.sh` copy it into the upstream at deploy time (per spec §12).

**Hand-off to qwen agent:** Tasks T42–T43 are partly deploy.sh integration work. Coordinate via intercom when reaching these.
