---
name: reply-draft
description: Draft, review and post replies to prospects who answered our WhatsApp outreach (component 6, drafting). Reads each new human reply the reply desk recorded, decides SEND or SKIP, researches the company, drafts per the messaging rules, runs two independent reviewers until green, and posts the draft to the lane's notice group for the owner. Use whenever the user asks to draft the replies, answer a prospect, run the reply desk, or a "Draft coming" ping appears, even if they only name the lane or company. Never sends to a prospect; sending a posted draft is scripts/reply-desk/Send-ReplyDraft.ps1, run only on the owner's named yes.
---

# Reply draft

The reply desk (`scripts/reply-desk/`) records each prospect reply in the lane's `replies.csv` and pings the owner. This skill writes the answer. It drafts and posts for the owner's review; it never messages a prospect, because a reply goes out only on her named yes.

Work in `<WORKSPACE_DIR>/lanes/<lane>/`. Read `AGENTS.md` first, then the workspace `rules/messaging.md` sections it lists plus "Replying to a prospect", and the lane's `lane.md` (working hours, `notify_to`). Cite those rules; never copy them into the repo.

## Inputs

- `replies.csv` (`time,key,folder,number,chat,msg_id,text,class`): every row with `class` other than `auto` is a human reply.
- `reply-drafts.csv` (`time,key,msg_id,draft_no,action,status,text,post_ids`): one row per reply answered. `draft_no` counts up per lane; one draft can cover several replies from the same company (one row each, same `draft_no`). `action` is `SEND` or `SKIP`; `status` is `drafted`, `posted`, `sent` or `unknown`; `text` holds the bubbles, separated by lines holding only `---`; `post_ids` holds the notice-group message ids of the post, separated by `;`.
- To do: human replies whose `msg_id` has no row in `reply-drafts.csv`.

## Procedure, per company (group the to-do replies by `key`)

1. **Read the conversation.** Every reply from that company in `replies.csv`, and the chat history through the gateway helpers (`Invoke-WahaGet "/api/<session>/chats/<chat>/messages"` from `scripts/outreach-send/Send-WhatsApp.psm1`). Read only the prospect's chat; the notice group is for posting only.
2. **Decide SEND or SKIP** by "Replying to a prospect". Auto-replies and chatbot menus: SKIP. Stop requests: SKIP (the desk already blocked the number). Refusals: SEND the open-door reply. Log a SKIP row with an empty `text` and `status=posted`, and post one line saying why.
3. **Read the prospect folder** `prospects/<folder>/`: the selling case, `outbox/*` (what we sent, and its angle) and `contacts.md` (how we got the number, for "how did you get my number").
4. **Research and handle** with the sales skills: `sales:account-research` for the company and the person; `sales:handle-objection` for any pushback; `sales:call-prep` once a meeting is agreed; `pricing` or `proposal-builder` only if fees come up.
5. **Draft** per messaging.md: apologise when we are late, answer their own words first, build on the outbox angle, offer an office visit with its purpose and two future weekday slots inside the lane's working hours, and make no claim the pack or research does not support. One idea per bubble.
6. **Review until green.** Two independent subagent reviewers, given the draft, their words, the outbox and the rules (not your reasoning):
   - a Singapore sales director: does it answer their words, with the right posture and tone;
   - a rules-and-pack checker: messaging.md, consistency with the pack, every claim supported.
   Fix only blocker, high and medium findings, then review again.
7. **Post** to the lane's `notify_to` chat (`Get-NoticeChat` in `SendNotice.psm1`, `Invoke-Waha '/api/sendText'`): first `*Draft N · Company* (they said: "...", D days ago)`, then one message per bubble so she sees the bubbles as they will go. Append the rows with `status=posted` and the returned message ids in `post_ids`.
8. **A changed draft.** Delete its old posts at once (`DELETE /api/<session>/chats/<chat>/messages/<id>` for each id in `post_ids`), repost, and update the rows' `text` and `post_ids`.

## Sending (not this skill)

On her yes naming the drafts: `pwsh -NoProfile -File scripts/reply-desk/Send-ReplyDraft.ps1 -Lane <lane> -DraftNo <n>[,<n>...]`. It refuses unless WhatsApp is `WORKING` and every draft is a posted SEND, sends the bubbles about 4s apart, re-reads the chat and marks each draft `sent` only when every bubble arrived exactly, else `unknown` (check the chat before any resend).

## Return

Per company: SEND or SKIP, draft number, review rounds, and anything left open.
