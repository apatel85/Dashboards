# CareerLaunch — AGENTLOG

## 2026-12-06 — v1.2.1 — SELECTED WORK LINK ON CLOUDFLARE
- **Ankit's request:** "Yes, update them" (point links at the new Cloudflare addresses, keep GitHub working).
- **What changed:** The three Selected Work links (Proof textarea, resume line, SAMPLE profile) now point to the public Cloudflare page https://apatel-public.pages.dev/Dashboards/SelectedWork/, which stays open to anyone and keeps working if the repo goes private. No other change; storage key stays v2.
- **Verification status:** Local checks: 3 links changed, gate.js intact. Live check after publish.

## 2026-11-30 — v1.2.0 — SENIOR MANAGER + VP ROLES
- **Ankit's request:** "Don't limit the jobs to Director Level, If senior Manager or Executive that can meet the criteria, consider those as well."
- **What changed:** Second Researched roles card with 10 Senior Manager / VP roles at 10 new companies (same research date, Nov 30, 2026), each with requirements, fit, gap and "Can the gap be closed?" — plus pipeline entries 11–20 as Saved. Best fits: Dun & Bradstreet Sr Mgr Compliance Monitoring & Analytics (Florham Park NJ hybrid, $113.9–191.4k — salary from mirrors, verify on Lever), Eisai Sr Mgr Commercial Data Investigation (Nutley NJ hybrid, $141.3–185.4k), Jerry.ai Sr Mgr BizOps & Analytics (remote, $200–230k + equity), BNY VP AI Strategy Lead (NYC; salary not in posting, Glassdoor VP total $153–234k; posted Sep 10 — verify still open). VP roles are flagged as title stretches; weakest fits (Justworks: 4 yrs managing engineers required; Arch: 7 yrs P&C insurance + Unqork + Snowflake must-haves) are stated plainly. Nothing applied — research only. Storage key stays v2.
- **Verification status:** Awaiting on-phone confirmation. Local checks: JS parses, gate.js intact, 20 role details, 20 closability assessments, no phone in file. Live Pages URL to be checked after push.

## 2026-11-30 — v1.1.1 — GAP-CLOSURE ASSESSMENT
- **Ankit's request:** "For every job post, check if I am meeting all the requirements. If not, list which one I am not and if that is something that I can satisfy what they are looking for."
- **What changed:** A "Can the gap be closed?" assessment added to each of the 10 researched roles, under the existing Gap line. Verdicts: closable tools (MySQL, Domo/Looker basics, dbt, R) vs. framable-but-not-claimable domain gaps (commercial pharma, APLD/RWD, claims) vs. hard blockers (Novartis: no MBA + on-site only; Traba: production ML/LLM required). No data-model change; storage key stays v2.
- **Verification status:** Awaiting on-phone confirmation. Local checks: JS parses, gate.js intact, 10 assessments, no phone in file. Live Pages URL to be checked after push.

## 2026-11-30 — v1.1.0 — RESUME + RESEARCHED ROLES
- **Ankit's request:** "Take my latest resume and add that to Job search app. Based on my resume and qualification, find me available opportunities in NY Metro area or outside with remote work option. Provide what the job requirement is and how I fulfill that role based on my experience. What is the salary range if provided."
- **What changed:** Real profile seeded in Setup (headline, target roles Director of Analytics / Head of AI/Automation, remote → open to hybrid); new Resume tab with the full Nov 30 job resume; 10 roles researched Nov 30, 2026 seeded into the pipeline as Saved + a Researched roles card with requirements, fit, gaps, salary and links per role (top 3: MediSpend Director AI & Innovation $200–250k remote; Lumicera/Navitus Director Analytics and Data $152–190k remote; Zelis Sr. Director Ideation Intelligence & Analytics $197–272k). Storage key bumped careerlaunch-v1 → v2 so the real defaults load (v1 held SAMPLE data only). Freelance SAMPLE leads untouched. Nothing applied — research only.
- **Privacy decision:** phone number deliberately left out of the public page — the repo is public; the full resume file is not in the repo. Email + LinkedIn included (already public).
- **Base-file catch:** the local copy lacked the `<script src="/Dashboards/gate.js">` line the repo copy has — the edit was applied to the repo version, not the local one, or this push would have stripped the PIN gate. Local copy now matches the repo.
- **Verification status:** Awaiting on-phone confirmation. Local checks: JS parses, gate.js intact, 10 role details, no phone in file. Live Pages URL to be checked after push.

## 2026-11-24 — v1.0.0 — NEW APP
- **Ankit's request:** "Let's start with Phase 1. For AI Job search — create something for me for Job search as well as freelance program. Review workflow, path and make the github hosted app."
- **What changed:** New single-file static app `CareerLaunch/index.html` (v1.0.0) + this log. Two tracks in one dashboard: Job (full-time remote) and Freelance ($75–$100/hr toward $10,000/month, with rate/hours calculator). Workflow adapted from AI Job Search (MIT) as web steps — Setup → Find → Rank → Apply → Interview → Outcome; freelance Lead → Qualify → Proposal → Contract → Deliver → Invoice. Data is localStorage only, export/import JSON, no server, no Supabase in v1. Seed data is clearly marked SAMPLE; no real CV or PII in the repo. Design follows the Mock B baseline.
- **Verification status:** Awaiting on-phone confirmation. Local checks: file renders as a single HTML page, all tabs / calculator / add-role / add-lead / export wired in JS. Live Pages URL to be checked after push; Ankit's phone check is the final gate.

## Decisions
- Local-only in v1 by design — profile data must never go in the public repo.
- No scraping, no auto-send. Follow-ups are drafts only, max 2, after 10 days quiet.
- AI-enthusiast-not-expert line is baked into the default profile headline.
- DeepMind-style all-day AI-evaluation roles are flagged for Ankit's call, not pursued automatically.
