---
name: reply-draft
description: Draft, review and post replies to prospects who answered our WhatsApp outreach (component 6, drafting). Reads each new human reply the reply desk recorded, decides SEND or SKIP, researches the company, drafts per the messaging rules, runs two independent reviewers for up to 3 rounds, and posts the draft to the lane's notice group for the owner. Use whenever the user asks to draft the replies, answer a prospect, run the reply desk, or a "Draft coming" ping appears, even if they only name the lane or company. Sends only through scripts/reply-desk/Send-ReplyDraft.ps1: on the owner's named yes, or with -Auto once the lane has 10 clean drafts in a row. Started headless by the reply desk.
---

# Reply draft

The reply desk (`scripts/reply-desk/`) records each prospect reply in the lane's `replies.csv` and pings the owner. This skill writes the answer. The reply desk starts it headless when a human reply has no draft. A reply goes out via `Send-ReplyDraft.ps1 -Lane <lane> -DraftNo <n>` on her named yes, or with `-Auto` once `Test-AutoSendReady` passes, straight after posting a reviewed SEND draft with no open findings. Her feedback on a draft that needs no change resets the trial: write the lane's highest `draft_no` to `reply-trial-start`.

Work in `<WORKSPACE_DIR>/lanes/<lane>/`. Read `AGENTS.md` first, then the workspace `rules/messaging.md` sections it lists plus "Replying to a prospect", and the lane's `lane.md` (`notify_to`). Cite those rules; never copy them into the repo.

## Inputs

- `replies.csv` (`time,key,folder,number,chat,msg_id,text,class`): every row with `class` other than `auto` is a human reply.
- `reply-drafts.csv` (`time,key,msg_id,draft_no,action,status,text,post_ids`): one row per reply answered; a draft covering several replies has one row each, same `draft_no`. `action` is `SEND` or `SKIP`; `status` is `posted`, `sent` or `unknown`; `text` holds the bubbles, separated by lines holding only `---`; `post_ids` holds the notice-group posts' full serialized ids (`true_<chat>_<id>[_<participant>]`), separated by `;`.
- To do: human replies whose `msg_id` has no row in `reply-drafts.csv`, grouped by `key` and `chat`: one draft per chat, oldest reply first, each posted and logged before the next starts. A `msg_id` logged in two lanes is drafted in the first; the other gets a SKIP row with the same `post_ids` and no post of its own.
- A new `draft_no` is the highest in `reply-drafts.csv` plus 1 (1 when empty). Write it only with `Add-ReplyDraftRows -LaneDir <lane dir> -Rows <rows>` (`Import-Module ./scripts/reply-desk/ReplyDrafts.psm1`), which holds the lock `Send-ReplyDraft.ps1` uses; never hand-edit the file.

## Procedure, per chat

1. **Read the conversation.** Every reply in that chat in `replies.csv`, and the chat history, read only for the prospect's chat (the notice group is for posting only):
   ```powershell
   Import-Module ./scripts/outreach-send/SendLog.psm1, ./scripts/outreach-send/Send-WhatsApp.psm1
   $msgs = @(Invoke-WahaGet "/api/$(Get-SendSetting WAHA_SESSION)/chats/$([uri]::EscapeDataString($chat))/messages" @{ limit = 100; downloadMedia = 'false' } | ForEach-Object { $_ })   # unwraps a nested single result
   ```
   `$chat` is the `chat` column as written, `@c.us` or `@lid`.
2. **An earlier draft for this chat** (status from its last row): `unknown` → run `Send-ReplyDraft.ps1 -Resolve -Lane <lane> -DraftNo <n>` first; if it stays unknown, post a one-line note to the group and start no new draft for that chat until she checks the chat and closes it (`-Resolve -Close`, her call only); once closed, a new `draft_no` may start. `posted` → redraft covering the old and new replies under the same `draft_no` (step 8 replaces its posts).
3. **Decide SEND or SKIP** by "Replying to a prospect". Auto-replies, chatbot menus and a bot's later messages: SKIP. Stop requests: SKIP (the desk already blocked the number). Refusals: SEND the open-door reply. A SKIP posts one line saying why and logs its rows with empty `text`, `status=posted` and that post's id in `post_ids`.
4. **Read the prospect folder** `prospects/<folder>/`: the selling case, `outbox/*` (what we sent, and its angle) and `contacts.md` (how we got the number, for "how did you get my number").
5. **Research and handle** with the sales skills: `sales:account-research` for the company and the person; `sales:handle-objection` for any pushback; `sales:call-prep` once a meeting is agreed; `pricing` or `proposal-builder` only if fees come up.
6. **Draft twice, then compare.** Two independent subagents (Sonnet), given steps 1-5's material but not each other's draft, each decide SEND or SKIP and draft per messaging.md "Replying to a prospect"; late means more than 24 hours since their reply. Build on the outbox angle, and make no claim the pack or research does not support. Offer the 30-minute, no-charge office visit with its purpose and two slots on different weekdays, at least two full working days after `Get-SgNow`, at 10:00 or 15:00 Singapore time, skipping Singapore public holidays. One idea per bubble. The drafts match when the decision, the answer to their words and the ask agree: review the shorter. If they differ, review the SEND draft, or the one closer to their words when both are SEND, and show the reviewers the other.
7. **Review, up to 3 rounds.** Two independent subagent reviewers (Sonnet, low effort), given the draft, their words, the outbox and the rules, not your reasoning; the "Replying to a prospect" bullets in messaging.md are their checklist:
   - a Singapore sales director: does it answer their words, with the right posture and tone;
   - a rules-and-pack checker: messaging.md, consistency with the pack, every claim supported.
   Fix blocker, high and medium findings, then send the fixed wording back to both. Post only the exact wording both approved; after 3 rounds without that, post it with the open findings listed.
8. **Post** to the lane's notice chat (`Import-Module ./scripts/outreach-send/SendNotice.psm1`; `Get-NoticeChat $laneDir` for the chat; `Invoke-Waha '/api/sendText' @{ chatId = $chat; text = $t }`): first `*Draft N · Company* (they said: "...", D days ago)` (company name from `prospects.csv`; D = whole days since the reply's time), then one message per bubble so she sees them as they will go. Keep each result's `id._serialized` (or `id` when it is a string) in `post_ids` and add the rows with `status=posted`. A changed draft: post the new one, add its rows with the new `post_ids` (the last row of a `draft_no` holds its current text), then delete every old post with `Invoke-WahaDelete -ChatId <notice chat> -MessageId <post id>` (`Send-WhatsApp.psm1`); if a delete fails, say so in the group.

## Return

Per chat: SEND or SKIP, draft number, review rounds, and any open findings.
