# Tests for scripts/reply-desk/ReplyClass.psm1. Fixture wordings are generic patterns; no real company, number or reply is used.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\reply-desk\ReplyClass.psm1') -Force

function Assert-Class([string]$Expected, [string]$Text, [string]$Why) { Assert-Equal $Expected (Get-ReplyClass $Text) $Why }

# Bots and auto-replies (R7).
Assert-Class 'auto' 'Hi, thank you for contacting Example Homes!' 'a thank-you greeting is auto'
Assert-Class 'auto' "Thank you for your message. We're unavailable right now, but will respond as soon as possible." 'an away message is auto'
Assert-Class 'auto' 'Our operating hours is from Mon to Friday, 0900 to 1730hrs.' 'office hours text is auto'
Assert-Class 'auto' 'Thank you for contacting Example Works! Please provide: 1. Type of service 2. Land size' 'a form-style menu is auto'
Assert-Class 'auto' '/start' 'a bot command is auto'
Assert-Class 'auto' 'This chat has been closed due to inactivity. Our customer service representative will be with you shortly.' 'a chat-closed notice is auto'
Assert-Class 'auto' 'Hello, thank you for contacting Example Swim School! To recommend a class, could you let us know your preferred day?' 'a business bot that asks questions is auto'

# Refusals and already-covered, including a thank-you that carries a refusal (R7).
Assert-Class 'refusal' 'No thanks' 'a plain refusal'
Assert-Class 'refusal' 'thank you. we already have this set in the same way' 'already covered'
Assert-Class 'refusal' 'Hi Sam, thank you for your message. We are good, we have a new team member in our accounts department. Rgds Gwen' 'a thank-you that says no is a refusal, not auto'
Assert-Class 'refusal' 'Not interested.' 'not interested'

# Source, context, stop.
Assert-Class 'source' 'Sorry how do you get my mobile no.?' 'a source question'
Assert-Class 'source' 'Where did you get my number from?' 'a source question, other wording'
Assert-Class 'context' 'What is this about?' 'a short question asking what this is'
Assert-Class 'context' 'Who is this?' 'who is writing'
Assert-Class 'context' 'Hi' 'a bare greeting'
Assert-Class 'context' 'Hello!' 'a bare greeting with punctuation'
Assert-Class 'stop' 'please remove me' 'a stop request'
Assert-Class 'stop' 'Stop messaging us' 'a stop request, other wording'
Assert-Class 'stop' 'Please do not contact this number again' 'a do-not-contact request'

# Priority and defaults (R8).
Assert-Class 'stop' 'Not interested, please remove us from your list' 'stop outranks refusal'
Assert-Class 'source' 'How did you get my number? Not interested.' 'a source question outranks a refusal'
Assert-Class 'interest' 'Yes please send me more details' 'an unmatched reply is interest or a specific question'
Assert-Class 'interest' 'Thanks for reaching out. I will pass it to my boss.' 'a first-person thank-you is human'
Assert-Class 'interest' "Thanks for reaching out and sharing this. I$([char]0x2019)ll pass it to the team, and someone will get back to you." 'a curly apostrophe still reads as first person'
Assert-Class 'interest' '' 'an empty text is treated as human, so nothing is lost'
Assert-Class 'interest' '   ' 'whitespace only is treated as human'

# Ranking a prospect with several replies.
Assert-Equal 'refusal' (Get-TopReplyClass @('auto', 'refusal', 'context')) 'refusal outranks context and auto'
Assert-Equal 'interest' (Get-TopReplyClass @('refusal', 'interest')) 'interest outranks refusal'
Assert-Equal 'stop' (Get-TopReplyClass @('interest', 'stop')) 'stop outranks everything'
Assert-Equal 'auto' (Get-TopReplyClass @('auto')) 'only auto stays auto'
Assert-Equal 'auto' (Get-TopReplyClass @()) 'no replies ranks as auto'
Assert-True (Test-HumanReplyClass 'context') 'context is a human class'
Assert-True (-not (Test-HumanReplyClass 'auto')) 'auto is not a human class'

Complete-Test
