# Working rules

Read this before writing files (step 4 onward), before building any visual item, and whenever a research or ledger script fails.

## File writes

- Write substantive Markdown/HTML through the host's file-write/edit capability. Keep long sales or research prose out of shell command strings; shell quoting corrupts prose.
- A necessary shell step does file operations/rendering only, and its result is verified before continuing.
- Use the known working host/path pattern; do not repeat a failed command unchanged.

## Visual build

- Reuse proven brand assets, embedded fonts and rendering commands.
- Before polishing a PDF/image, check the content's fit and reading order at the intended size, and decide whether an inline diagram helps this item. Do not force a standalone diagram into the PDF if it becomes unreadable.
- Keep the purposeful standalone image and the final render inspection.
- This does not dictate one layout or justify removing substantive copy to fit a template.

## Research tooling fallback

If host-specific research/ledger scripts cannot run:

- List sources manually in the existing research/workings file with exact URLs, inspected claim support, access dates/status, evidence strength and material limits.
- State which tooling failed and what did not run; do not claim ledger/catalog validation.
- Source inspection and counterevidence still apply. A script failure alone does not block the research.
