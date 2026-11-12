---
name: sales-navigator
description: Operate LinkedIn Sales Navigator in Claude in Chrome on the logged-in account (version 1, 2026-11-10 12:44). Finds people at a named company by a caller-supplied role list and checks Open Profile, sends one supplied approved item (InMail, Open Profile message or connection note) to one supplied profile URL exactly as written, reads InMail credits left, counts its own daily profile views against the sales-plan limit, and stops on any LinkedIn warning. Use whenever contact-discovery needs LinkedIn people or an Open Profile check, or outreach-send needs a LinkedIn item sent or the credits read, even if the request only says "Sales Navigator" or "LinkedIn". Do not use for picking prospects or recipients, choosing an angle, writing or editing message text, or counting the send cap; the caller does those.
---

# Sales Navigator

A pure operator: it does what the caller names in Sales Navigator and returns what it saw. Every decision (who, what to say, how many) stays with the caller.

Resolve every workspace path from `WORKSPACE_DIR`.

## Inputs

1. Check Claude in Chrome is connected (the caller may name the browser) and `linkedin.com/sales` is signed in. If not, stop and return `stop-signal: not signed in`.
2. Read the LinkedIn bullet of `<WORKSPACE_DIR>/rules/sales-plan.md` for the daily profile-view limit. If it is missing, stop and say so.
3. The request supplies the operation and its inputs. A missing input is returned as "missing: <input>", never guessed.

## Rules

- Never pick a prospect or recipient, choose an angle, or write, shorten or edit message text. Text arrives approved; paste it exactly. A request with no text for a send returns `missing: text`.
- Never count or enforce the send cap or window; the sender does. This skill counts only its own profile views.
- Act like a person. Use real clicks and scrolling in one tab; reach a profile by clicking its row in a search or the lane's saved list (search the person by name and company if needed), never by typing its URL, never script the page (no javascript_tool or network reads on linkedin.com); pause 3-12 seconds at random between steps, scroll and read a profile 20-60 seconds before acting, and leave a few seconds between page loads.
- Stop at any LinkedIn warning, CAPTCHA, unusual-activity notice, forced logout or unexpected page and return `stop-signal: <what was seen>`. Never try to solve or work around one; a person must clear it.
- Check an item fits its LinkedIn row in `rules/messaging.md` (Immediate scope: first-contact outputs per prospect) before pasting. Too long returns `refused: over limit`; never trim it.
- If you cannot tell whether a send went through, return `unknown`; never resend.

## Operations

**Find people.** Input: company keywords, role list. Search accounts with each keyword the way people name the firm (`ABC Reno` or `ABC` for ABC Renovation & Construction Pte. Ltd., a trading name, an abbreviation), never the full legal name or UEN; pick the account whose website or address matches. Then open lead search on that account, filter by function and seniority for each role, and read the result list; open a profile only when its Open Profile status or seniority is not shown in the list. Return one line per person: profile URL, role, seniority, `open: yes|no`. Return only people matching the supplied roles.

**Save to list.** Input: list name, profile URLs. Open the named lead list (create it if absent), save each supplied person to it from the search results, and return `saved: <n>`. Never choose people.

**Send one item.** Input: type (`inmail`, `open`, `note`), profile URL, text (and subject for an InMail). Reach the profile as above and open it, send through the matching control exactly as written, confirm the interface shows it sent, then read credits left. Return `sent` or `failed: <reason>` or `unknown`, and `credits-left: <n>` read from the interface. If the control for the type is not available (for example `open` on a non-Open profile), return `refused: <type> not available` and send nothing else.

Default to the free items: an Open Profile message, else a connection note; an InMail only when the caller supplies one.

**Read credits.** Open the InMail credits display and return `credits-left: <n>`.

## Profile-view count

Each profile opened counts one view. Keep the day's count in `<WORKSPACE_DIR>/sales-navigator-views-YYYY-MM-DD.txt` (one number; create at 0). Read it before each profile open and write it after. At the limit, stop and return `stop-signal: profile-view limit reached (<n>)`.

## Return

The operation's lines, then views today (`views: <n>/<limit>`) and `credits-left: <n>` when read.

## Learned

Interface quirks found in use. Each session adds one line when it finds a new quirk or corrects one, and removes a line the interface has made untrue; keep each to one sentence.

- Credits reset on the 1st of the month (UTC); a credit returns when the recipient replies.
