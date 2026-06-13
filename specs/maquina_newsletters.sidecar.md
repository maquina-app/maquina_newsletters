# MaquinaNewsletters — Spec Sidecar (v1 errata & decisions)

Companion to `specs/maquina_newsletters.html` (Spec draft v1). The HTML spec is the
source of truth for **intent**; this sidecar records corrections, gaps, and binding
decisions discovered during implementation that the HTML has not yet absorbed. When the
two disagree, **this sidecar wins** until the HTML is revised.

- Scope: only items that change code or close a gap. No restating the spec.
- Each item: section reference · problem · decision · status.
- Status legend: ☐ ahead (not yet built) · ◐ partially built · ☑ already fixed in code.

Last reviewed against the codebase: branch `main`, through T17 (mailer views).

---

## A. State-machine completeness — `sending` is the missing link

The whole §4 state machine pivots on `sending`, but the §8 reference jobs skip it. These
must be fixed together before the send path is built (T-jobs, still ☐).

### A1 — `start_sending!` is never called  ☐
**§4, §8 Pattern B.** The schedule flow enqueues `SendBatchJob.perform_later(id, 0)` and
`perform` transitions straight to `mark_sent!`. The record never enters `sending`.

**Decision:** Batch index `0` is responsible for the `scheduled → sending` transition.
Guard it so day-2+ re-runs and retries don't re-fire:

```ruby
def perform(newsletter_id, batch_index)
  newsletter = Newsletter.find(newsletter_id)
  newsletter.start_sending! if batch_index.zero? && newsletter.scheduled?
  # ...
end
```

### A2 — `mark_failed!` is never called  ☐
**§4 (`sending → failed`).** No job rescues anything, so a hard mailer error leaves the
record stuck in `sending` while the job dies into Solid Queue's dead set.

**Decision:** `SendBatchJob` rescues `=> e`, calls `newsletter.mark_failed!`, then
re-raises so Solid Queue/Mission Control still records the failure for the operator.
Transient errors are left to ActiveJob retries *above* this rescue (use `retry_on` for the
known-transient classes; `mark_failed!` is for the terminal case only).

### A3 — `recipients_count` is never written  ☐
**§3 schema** ("set when first batch fires") — no code sets it.

**Decision:** Set it once, in the batch-0 transition, from the resolved list size:
`newsletter.update!(recipients_count: recipients.size)` alongside `start_sending!`.
(If we decide it isn't worth the per-batch drift, drop the column instead — but do one or
the other; a permanently-null documented column is the worst option.)

### A4 — Pattern A (all-at-once) is unimplementable as written  ☐
**§8 Pattern A** references `MarkSentIfCompleteJob` that "watches the queue." It is not in
the §12 directory layout, is never specified, and **cannot be implemented reliably**: with
no per-recipient tracking and only job-level visibility, there is no signal that all
`deliver_later` jobs finished.

**Decision:** **Delete Pattern A.** `batch_size = 0` means "a single batch containing every
recipient," handled by the *same* `SendBatchJob` code path (one slice = the whole list →
`mark_sent!` immediately after it sends). One job class, one transition path, no phantom
completion watcher. Remove `MarkSentIfCompleteJob` from §8 and §12.

---

## B. Preview routing — pick one of three contradictory specs  ☐/◐

The preview action is described **three incompatible ways**:

| Source | Route | Maps to |
|---|---|---|
| §10 routes block | `collection { get :preview }` | `newsletters#preview` (id via query string) |
| §10 prose header | `/backstage/newsletters/:id/preview` (member) | — |
| §12 directory layout | `previews_controller.rb` + `previews/show.html.erb` | `previews#show` |

Current `config/routes.rb` uses the **collection** form (`newsletters#preview`). The routing
test (`test/routing/.../newsletters_routing_test.rb`) was edited to assert
`maquina_newsletters/previews#show`. They currently disagree — the test will not pass
against the live routes.

**Decision:** Adopt the **member route → dedicated previews controller**:

```ruby
resources :newsletters do
  member do
    get :preview, to: "previews#show"
    # ... existing member routes
  end
  # no collection :preview
end
```

Rationale: the iframe previews exactly one newsletter, so `/newsletters/:id/preview` is the
honest RESTful shape; it matches the `previews_controller` + `previews/show` already in §12;
and it removes the query-string id. **Action:** update `config/routes.rb` to match, keep the
test as edited.

---

## C. Batching delivery semantics — re-query + index slicing is unsafe  ☐

**§6 (re-query per batch) × §8 (`each_slice` + `batches[batch_index]`).**

`resolved_recipients` has **no `ORDER BY`** (confirmed in the implemented model), and §6
re-queries the list at the start of *each* batch — jobs that run a day apart. `pluck` order
is not guaranteed stable, so `batches[batch_index]` on a re-ordered/re-sized list can send a
recipient **twice** (shifts into an earlier slice) or **skip** them. §6 admits "recipients
may shift" but not this duplicate/skip mechanism.

**Decisions:**
1. **Add a stable order** to `resolved_recipients` (`.order(attr_name)` before `pluck`, or
   sort the resulting array). Required regardless of snapshotting. ☑-adjacent: the method
   exists and is public; just add ordering.
2. **State the real trade-off in §6:** per-batch re-query gives zero-PII-storage at the cost
   of *exactly-once* delivery. Deterministic exactly-once is the v2 snapshot column. Say so.
3. **Isolate per-recipient failures (A2 cousin).** Inside the batch loop, `deliver_now` for
   recipient _n_ raising must not re-send to recipients _1..n-1_ on retry. Wrap each send in
   a `rescue` that records the failure and continues; only escalate to `mark_failed!` if the
   whole batch is unrecoverable. Otherwise a single bad address re-spams the batch.

---

## D. Example test code in §13 will not run as written  ☐

Future implementers copy these verbatim. Fix in the HTML so they don't.

- **`http_basic_auth username:, password:`** (controller + integration tests) — not a real
  Rails helper. Use:
  ```ruby
  def auth_headers
    { "Authorization" =>
      ActionController::HttpAuthentication::Basic.encode_credentials("test", "test") }
  end
  # get url, headers: auth_headers
  ```
- **`(Time.current + 1.day).within(5.seconds)`** in `assert_enqueued_with(at:)` — `Time#within`
  does not exist. Assert against a range, or drop `at:` and check the enqueued job's
  `scheduled_at` separately.
- **`assert_not_respond_to newsletter, :duplicate!`** ("sent is terminal") is a tautology —
  nothing responds to `duplicate!`, so it passes no matter what. Test terminality directly:
  assert there is no transition method leaving `sent` (e.g. no edge in `STATUSES`/transition
  table that sets a non-`sent` status from `sent`).
- **Private vs public mismatch:** §13 model test calls `n.send(:resolved_recipients)`
  (implying private); the implemented method is **public**. Make the spec call it publicly
  (`n.resolved_recipients`).

---

## E. Smaller items / guards

- **E1 `schedule!` accepts a past `scheduled_at`**  ☐ — no guard, so a past time fires
  immediately. Add a validation (or a UI `min` on the date picker). Decide whether "schedule
  in the past = send now" is intended; if so, document it rather than leaving it implicit.
- **E2 Exclusion list is console-only** (§6)  ☐ — acceptable for v1 as stated. Optional
  ergonomics: a rake task `maquina_newsletters:exclude[email]` / `:unexclude[email]` to avoid
  opening a console. Not required.
- **E3 `back_to_draft!` / NOT NULL `batch_size`**  ☑ — the HTML §3 model sets
  `batch_size: nil`, which would violate the `null: false` column. The **implemented** model
  already resets to `0`. Correct the HTML to match the code.

---

## Suggested fix order

1. **B** (routing) — unblocks the routing test, smallest blast radius.
2. **A1–A4 + C** as one pass when the job/controller send-path lands — they're entangled.
3. **D** — spec hygiene, do alongside writing the real tests so the examples match reality.
4. **E** — opportunistic.
