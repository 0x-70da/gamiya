# Prompt template — next MVP

Copy, replace `{{N}}` (and optionally the notes at the bottom), paste into T3 Code. Start a **fresh thread/session for each MVP**.

---

```
Proceed with MVP {{N}} of the Gamiya app.

## Before you write any code
1. Read AGENTS.md and PLAN.md completely, plus docs/BACKEND.md and docs/DECISIONS.md.
2. Check that every previous MVP is ticked in the PLAN.md tracker. If not, stop and tell me.
3. Run `git status`, `pnpm doctor`, and `pnpm check` to confirm the environment works and the baseline is clean and green. If anything is red, stop and tell me before changing code.
4. Follow AGENTS.md section 8: sync `main`, create the branch `mvp-{{N}}-<short-name>`, and push it.
5. Write a short plan for MVP {{N}}: the vertical slices in order, which skills you will use and why (supabase, supabase-postgres-best-practices, the Flutter/Dart skills, project skills, MCP servers if connected), and any ambiguity you resolved. Record decisions in docs/DECISIONS.md. Don't wait for approval unless something blocks you.

## Implementation
- Implement exactly the scope of MVP {{N}} from PLAN.md. Nothing from other MVPs or the backlog.
- Follow the PLAN.md invariants and every rule in AGENTS.md: schema only through migrations, RLS on every table, mutations only through security-definer RPCs with explicit grants, money as integer piasters, Cairo time handling, RTL/i18n, secrets never in the app.
- Load the `supabase` and `supabase-postgres-best-practices` skills before touching migrations, RLS, RPCs, Realtime, Edge Functions or Auth. Use the Flutter/Dart skills before writing the related Flutter code.
- Work in small vertical slices: contract in docs/BACKEND.md -> migration + RLS + RPC -> pgTAP + Vitest tests -> Flutter data source/repository/controller -> screens -> widget tests. Tests are written in the same slice, not afterwards.
- If you need any API key or environment variable, add it to `.env.example` (with a comment: what it is, where I get it, public or secret, who uses it) and leave the value empty. Make the code fail fast with a clear message when it is missing. Never invent values and never put secret/service-role keys in the app.
- If you can delegate: backend agent -> supabase/, tests/, scripts; mobile agent -> apps/mobile; a reviewer agent -> read-only review of the final diff against PLAN.md invariants, AGENTS.md rules, RLS/RPC security, missing tests, RTL issues and secret leakage. You (the orchestrator) own shared files and run the final verification yourself.
- Commit after every green slice using Conventional Commits.

## Verification (mandatory, do not skip)
1. `pnpm check` must be fully green: backend gate (db reset, db lint, pgTAP, types up to date, lint/typecheck, Vitest, Deno checks) and mobile gate (format, analyze, tests, `flutter build apk --debug`).
2. Write the e2e flow for this MVP in apps/mobile/integration_test. Start the headless emulator (`pnpm emulator:start`) and run `pnpm e2e:mobile`. If KVM or the emulator is unavailable, say explicitly that e2e was NOT executed, why, and give me the exact command. After UI changes, take screenshots with adb and inspect them (RTL and English).
3. Do not weaken any check to get green (no ignores, skipped tests, loosened lint rules, disabled RLS). Fix root causes.
4. Review your own diff against the MVP's scope and the generic Definition of Done in PLAN.md. Fix gaps.

## Wrap-up
- Update docs/BACKEND.md and docs/DECISIONS.md, and tick MVP {{N}} in the PLAN.md tracker (only if everything above is verified).
- Push the branch, open a PR to `main` with the final report as its body, and squash-merge it only if `pnpm check` is green (AGENTS.md section 8). Tag `mvp-{{N}}` after the merge.
- Do NOT start MVP {{N+1}}.
- Finish with the "Final report" in the format defined in AGENTS.md section 11: real command output summaries, security review summary, and the manual steps I must do (including every new variable in .env.example).

## Extra notes for this run (optional)
<!-- e.g. "I filled .env with the local Supabase keys", "google-services.json is in apps/mobile/android/app" -->
```

---

## Tips

- **MVP 0 note to add:** "My Android SDK, AVD and Flutter are already installed in this Codespace. The AVD is named `<name>`. Check `/dev/kvm` first and tell me the result."
- **Resume after an interrupted session:** "Continue MVP {{N}}. Read AGENTS.md, PLAN.md, git log and git diff, work out what is done and what remains, then continue with the same verification and wrap-up rules."
- If the final report says e2e was not executed, run `pnpm emulator:start && pnpm e2e:mobile` yourself before moving on.
- Skills to install before MVP 0 (project scope): `npx skills add supabase/agent-skills`, `npx skills add flutter/agent-plugins --skill '*' --agent universal`, `npx skills add dart-lang/skills --skill '*' --agent universal`.
