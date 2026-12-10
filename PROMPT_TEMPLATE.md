Proceed with MVP {{N}} of the Gamiya app.

## Before you write any code

1. Read AGENTS.md and PLAN.md completely, plus docs/BACKEND.md, docs/DECISIONS.md and the latest file in docs/releases/.
2. Check that every previous MVP (and Chore R) is ticked in the PLAN.md tracker. If not, stop and tell me.
3. Run `df -h` and `git status`. `pnpm doctor` is a legacy local check that expects Docker/KVM/AVD and may download an NDK; do not run it in this no-Docker Codespace. Run `pnpm check:mobile` for the local Flutter baseline. The current `pnpm check`/`pnpm check:backend` scripts start local Docker Supabase and reset its database; do not run them here. Use only the verified hosted dev-project checks in `docs/DECISIONS.md` for backend work. If an applicable baseline check is red, stop and tell me before changing code.
4. Follow AGENTS.md section 8: sync `main`, create the branch `mvp-{{N}}-<short-name>`, and push it.
5. If AGENTS.md or PLAN.md contradict what the repo actually has (scripts, workflows, tooling), fix the docs in the same PR and tell me.
6. Write a short plan for MVP {{N}}: the vertical slices in order, which skills and MCP tools you will use and why, and any ambiguity you resolved. Record decisions in docs/DECISIONS.md. Don't wait for approval unless something blocks you.

## Implementation

- Implement exactly the scope of MVP {{N}} from PLAN.md. Nothing from other MVPs or the backlog.
- Follow the PLAN.md invariants and every rule in AGENTS.md: hosted Supabase dev project only (never production, no destructive operations), schema only through migration files, RLS on every table, mutations only through security-definer RPCs with explicit grants, advisors after every migration, regenerated types, namespaced test data with cleanup, money as integer piasters, Cairo time handling, RTL/i18n, secrets never in the app.
- Load the `supabase` and `supabase-postgres-best-practices` skills before touching migrations, RLS, RPCs, Realtime, Edge Functions or Auth. Use the Flutter/Dart skills before writing the related Flutter code. Use the Supabase, Dart/Flutter and BrowserStack MCP servers where they help.
- Work in small vertical slices: contract in docs/BACKEND.md -> migration + RLS + RPC -> DB tests + Vitest tests -> Flutter data source/repository/controller -> screens -> widget tests. Tests are written in the same slice.
- If you need any API key or environment variable, add it to `.env.example` (comment: what it is, where I get it, public or secret, who uses it) with an empty value, make the code fail fast when it is missing, and list it under manual steps. Never put secret/service-role keys in the app.
- If you can delegate: backend agent -> supabase/, tests/, backend scripts; mobile agent -> apps/mobile; a reviewer agent -> read-only review of the final diff against PLAN.md invariants, AGENTS.md rules, RLS/RPC security, missing tests, RTL issues and secret leakage. You (the orchestrator) own shared files and run the final verification yourself.
- Commit after every green slice (Conventional Commits) and push.

## Verification (mandatory, do not skip)

1. `pnpm check:mobile` fully green, safe backend checks run against the verified hosted dev project, and Supabase security/performance advisors checked with no new findings. Do not use the legacy Docker/reset `pnpm check:backend` script here.
2. Open the PR and wait for CI (`gh pr checks --watch`). CI must be green (it builds the debug APK).
3. Write the e2e flow for this MVP in apps/mobile/integration_test. The repository currently has no BrowserStack App Automate runner or `pnpm e2e:bs` script; if it is still absent, report automated device e2e as NOT EXECUTED and why. Also do one exploratory pass on a BrowserStack real device through the BrowserStack MCP using the debug APK artifact from CI: walk the MVP's main flow, screenshot each step, inspect the screenshots (Arabic/RTL and English), end the session. If BrowserStack is unavailable, say explicitly that device testing was NOT EXECUTED and why.
4. Do not weaken any check to get green.
5. Review your own diff against the MVP's scope and the generic Definition of Done in PLAN.md. Fix gaps.

## Release (every MVP ships an APK)

- Bump `apps/mobile/pubspec.yaml` to `0.{{N}}.0+{{N}}` (patch/build number up for re-releases; the build number never decreases).
- Write `docs/releases/mvp-{{N}}.md`: what's new, how to test it on a phone step by step, known limitations, which backend project it uses, install instructions.
- After the squash-merge, tag `mvp-{{N}}` on `main` and push the tag. Watch the release workflow (`gh run watch`), confirm with `gh release view mvp-{{N}}`, and give me the release URL. If it fails because of missing secrets or variables, tell me exactly what to set.

## Wrap-up

- Update docs/BACKEND.md and docs/DECISIONS.md, and tick MVP {{N}} in the PLAN.md tracker (only if everything above is verified).
- Do NOT start MVP {{N+1}}.
- Finish with the Final report in the format of AGENTS.md section 12: real command output summaries, CI result, device status, security review, the release URL with the "how to test on your phone" steps, and the manual steps I must do (including every new variable in .env.example).

## Extra notes for this run (optional)

<!-- e.g. "google-services.json is ready and GOOGLE_SERVICES_JSON_BASE64 is set as a GitHub secret" -->

```

---

## Tips

- **Resume after an interrupted session:** "Continue MVP {{N}}. Read AGENTS.md, PLAN.md, git log, git diff and the open PR, work out what is done and what remains, then continue with the same verification, release and wrap-up rules."
- **Hotfix after a release:** "Hotfix for MVP {{N}}: <bug>. Write a failing test first, fix it, run the gates, open a PR, merge when CI is green, bump `pubspec.yaml` to `0.{{N}}.1+<next build number>`, and release it with the tag `mvp-{{N}}-fix1`. Make sure the release workflow accepts that tag and its version check understands the patch number; update docs/releases accordingly."
- If the final report says device testing was not executed, run the BrowserStack runner only if it exists. Do not assume `pnpm e2e:bs` is available; confirm the root package script first.
- Installing a release on the phone: open the Release page on the phone while logged into GitHub, download `gamiya-mvp-N-arm64.apk`, allow "install unknown apps", install. If the phone says the package is incompatible, ask the agent for a universal APK.
```
