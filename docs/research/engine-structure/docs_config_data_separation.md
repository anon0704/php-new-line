# Separating code, configuration, data and documentation by audience

Labels: **[V]** means confirmed by a search or fetch this session (the search-result abstract or summary, not always the full text). **[K]** means taken from well-known primary sources but not re-fetched this session; the canonical URL is given, so check it before quoting. **[Opinion]** means community or practitioner view.

## (a) Documentation organised by audience and purpose

### Takeaway
Diataxis splits docs by user need: learning, doing a task, looking something up, understanding. Research shows the most common documentation complaint is about installation and setup, which is the IT team's domain. Many READMEs leave out purpose and status. So write for three audiences, each with its own entry point, and put most of the testing effort into installation and setup docs.

### Cited Findings
- [K] Diataxis has four modes. Tutorials are for learning. How-to guides help someone do a task. Reference is for looking up information. Explanation is for understanding. Each mode has a separate purpose, and mixing them is the main cause of poor docs. — [diataxis.fr](https://diataxis.fr/)
- [V] Aghajani et al., ICSE 2019, "Software Documentation Issues Unveiled": the authors mined 878 documentation-related artifacts from mailing lists, Stack Overflow, issue trackers and pull requests, and built a taxonomy of documentation issues. — [ICSE 2019](https://2019.icse-conferences.org/details/icse-2019-Technical-Papers/49/Software-Documentation-Issues-Unveiled); [review](https://neverworkintheory.org/2021/10/06/software-documentation-issues-unveiled.html)
- [V, secondary] In the ICSE 2020 follow-up, 146 practitioners validated the taxonomy and reported "inappropriate installation instructions" as the most frequent issue. This comes from a citing paper, not the original. — [arXiv 2404.14637](https://arxiv.org/pdf/2404.14637)
- [V] Prana et al., EMSE 2018 (presented at ICSE 2019): 4,226 README sections from 393 repositories, sorted into What, Why, How, When, Who, References, Contribution and Other. What and How are common. Many READMEs lack purpose and status. Section labels helped 20 professionals find information. — [arXiv 1802.06997](https://arxiv.org/abs/1802.06997)
- [K] Docs-as-code means docs live in the same repository as the code, in plain text, go through review, and get CI checks. — [Write the Docs](https://www.writethedocs.org/guide/docs-as-code/)
- [K] Google SRE says each alert should link to a playbook or runbook. This is operator documentation, kept separate from developer docs. — [SRE book, ch. 11](https://sre.google/sre-book/being-on-call/)

### Inferences
- Engine repository:
  - `README` covers What, Why and Status, for the builder and IT.
  - `docs/install` holds how-to guides plus a tested install checklist, for IT.
  - `docs/reference` covers config keys and skill contracts.
  - `docs/explanation` covers design rationale and ADRs.
- End users (PHP staff) get a short tutorial and how-to guides. These live in the Drive workspace, or are surfaced by skills, not kept in the code repository.
- Installation docs are where failures concentrate, so run a fresh-install walkthrough before each IT handover.

### Gaps
- I found no study comparing the documentation needs of operators and end users directly, other than the installation finding above.

## (b) Engine (code) vs per-deployment configuration and data

### Takeaway
Twelve-Factor says: one codebase, many deploys, with config and backing services kept outside the code. Mature tools follow an engine-vs-instance pattern. Most deployment failures come from parameter mistakes, so per-deployment setup should be small, schema-validated and checked at start-up.

### Cited Findings
- [K] Twelve-Factor App rules:
  - One codebase tracked in revision control, many deploys.
  - Config is everything that varies between deploys, and it is kept strictly separate from code.
  - Backing services are attached resources, referenced by locator or credentials held in config.
  - Test: the code could be open-sourced at any moment without exposing credentials.

  Sources: [12factor.net/config](https://12factor.net/config); [codebase](https://12factor.net/codebase); [backing services](https://12factor.net/backing-services)
- [K] Examples of the engine-vs-instance pattern:
  - dbt keeps the project (models, in Git) separate from `profiles.yml` (connections, per user or environment, outside the project). — [dbt docs](https://docs.getdbt.com/docs/core/connect-data-platform/profiles.yml)
  - Home Assistant keeps the core apart from a user-owned `config/` directory and has a "check configuration" step. — [HA docs](https://www.home-assistant.io/docs/configuration/)
  - Terraform splits reusable modules from per-environment root modules and variables. — [Terraform modules](https://developer.hashicorp.com/terraform/language/modules)
  - Static site generators like Hugo keep themes (the engine) separate from site content and config. — [Hugo](https://gohugo.io/getting-started/directory-structure/)
- [V] Yin et al., SOSP 2011, studied 546 real misconfigurations:
  - Parameter mistakes caused 70.0–85.5% of them.
  - 38.1–53.7% of parameter mistakes were illegal values that break a format or rule.
  - 12.2–29.7% were conflicts between values.
  - 21.7–57.3% involved settings outside the examined software.

  Sources: [paper](https://www.sigops.org/s/conferences/sosp/2011/current/2011-Cascais/12-yin-online.pdf); [NetApp](https://www.netapp.com/atg/publications/publications-an-empirical-study-on-configuration-errors-in-commercial-and-open-source-systems-20115823)
- [V] Xu & Zhou, ACM CSUR 47(4), 2015: a survey whose scope includes configuration-free or easy-to-configure systems, hardening against errors, and automated deployment and monitoring. I have only a secondary description, not the full text. — [DOI](https://doi.org/10.1145/2791577); [Heidelberg survey](https://aip.ifi.uni-heidelberg.de/fileadmin/papers/2018/Andrzejak-Friedrich-Wotawa-CONFWS2018.pdf)
- [K] Xu et al., FSE 2015, "Hey, you have given me too many knobs!": most configuration parameters are rarely set by users, which argues for fewer settings and good defaults. — [paper](https://cseweb.ucsd.edu/~tixu/papers/fse15.pdf)

### Inferences
- The Git repository is the engine: skills, scripts, schemas and templates. It holds no PHP business data, which matches the repository's data-boundary rule.
- The Drive folder is the instance. One small `workspace config` file per deployment covers Drive root, mailbox, approvers and limits. Business rules, prompts' variable content, prospects and outputs also live there.
- A validation step should run before any skill. It should check for missing keys, check paths exist, check value formats, and check that settings do not conflict. That addresses the illegal-value and conflict classes Yin et al. found.
- Ship an example config with defaults, and expose very few settings.
- Credentials never go in the repository or in Drive docs. Use an environment or secret store.

### Gaps
- I found no studies on LLM or agent "engine vs workspace" layouts. The pattern is drawn from analogous tools.

## (c) Recording design decisions

### Takeaway
Nygard-style ADRs are lightweight and widely copied. Empirical studies show adoption is growing but often shallow, and the measured benefits are modest. They help most with knowledge transfer and team handover, which is the IT handover case here.

### Cited Findings
- [K] Nygard (2011): a short numbered markdown file per decision, with Title, Status, Context, Decision and Consequences. Records are never deleted, only superseded. — [Cognitect blog](https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions)
- [V] Buchgeher et al., IEEE Access 2023, a GitHub mining study: ADR uptake is modest but growing, and about half of adopting repositories have only 1–5 ADRs. — [JKU](https://research.jku.at/en/publications/using-architecture-decision-records-in-open-source-projects-an-ms/); [DOAJ](https://doaj.org/article/f838f2a538ea48e7a3b15ce99befe612)
- [V] ECSA 2024 action research at an industry company: over three months, ADRs helped documentation culture, knowledge transfer and prioritisation, and team cooperation improved. — [ECSA 2024](https://conf.researchr.org/details/ecsa-2024/ecsa-2024-research-papers/9/Introducing-Architecture-Decision-Records-in-Practice-An-Action-Research-Study)
- [V] Earlier action research (Chalmers) found challenges in culture, tacit knowledge, documentation process and tooling. — [Chalmers](https://research.chalmers.se/publication/538920)
- [V, search summary only] ICSA 2026, 921 repositories and about 5,800 ADRs: about 63% were created already marked "accepted", and correlations with quality and issue metrics were small. — [ICSA 2026](https://conf.researchr.org/details/icsa-2026/icsa-2026-papers/34/Architecture-Decision-Records-Adoption-Impact-and-Developer-Engagement-in-Open-Sou)

### Inferences
- Keep `docs/decisions/NNNN-title.md` in the engine repository, in Nygard format. Write ADRs only for decisions that are costly to reverse, such as the Drive-as-instance split and the approval gates.
- Record the alternatives considered. Do not mark a record "accepted" before review. That avoids the rubber-stamp pattern found in the ICSA 2026 study.
- Business decisions about messaging and pricing stay on Drive, consistent with the repository's single-source-of-truth rule.

### Gaps
- I did not re-verify Weinreich and Groher's survey on decision documentation, so it is not cited here.

## (d) Where business rules and prompts that non-developers edit should live

### Takeaway
There is little direct empirical evidence. By the Twelve-Factor and engine/instance logic, content that varies by deployment or is owned by the business is instance data, not code. It belongs where its owners edit it, which is Drive, while the engine holds the logic and the schemas that check that content.

### Cited Findings
- [K] Twelve-Factor defines config as whatever varies between deploys. — [12factor.net/config](https://12factor.net/config)
- [K] Rules-engine practice, for example Fowler's caution in "RulesEngine": externalised rules let business users edit them, but they can become hard to test and reason about. — [martinfowler.com](https://martinfowler.com/bliki/RulesEngine.html)
- [Opinion] Practitioners commonly advise versioning prompts like code, with tests and evals. — no single authoritative source verified.

### Inferences
- Engine prompts, meaning instructions, structure and safety gates, stay in Git and are reviewed.
- Business content, meaning messaging, offers, tone and prospect criteria, stays on Drive. Skills read it at run time.
- Validate that content against a schema or checklist, and log which Drive version was used for each output. That gives traceability without copying the content into the repository.

### Gaps
- I found no peer-reviewed study on where non-developers should keep LLM prompts or business rules.
