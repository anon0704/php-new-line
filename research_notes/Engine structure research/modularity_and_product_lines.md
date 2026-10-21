# Modular decomposition and variability management: academic foundations for a lane-based outreach engine

Labels: **[V]** = checked against a primary or bibliographic source fetched or searched in this session. **[R]** = standard citation from the researcher's own knowledge; not re-checked this session. Treat it as unverified until someone checks it. **[I]** = inference.

## Q1. Core modularity anchors: exact citations and claims

### Takeaway
All five anchors exist and are cited correctly. The weak point is Conway's law: it is not a settled empirical law. The best review (Colfer & Baldwin 2016) finds mirroring "common but not universal", and open-source and digital-tool projects mostly contradict it. Baldwin & Clark's "operators" and Ousterhout's deep/shallow modules come from a book and a monograph, not from empirical results.

### Cited Findings
- **Simon 1962 [V]:** "The Architecture of Complexity", *Proceedings of the American Philosophical Society* 106(6):467–482 (read 26 Apr 1962). Its core idea is near-decomposability: complex systems that survive are hierarchic, and links inside a subsystem are stronger than links between subsystems. — [PDF (UW mirror)](https://homes.cs.washington.edu/~ztatlock/599z-17sp/papers/complexity-simon-62.pdf); [PDF (UVM mirror)](https://pdodds.w3.uvm.edu/research/papers/others/1962/simon1962a.pdf)
- **Conway 1968 [V]:** "How Do Committees Invent?", *Datamation* 14, April 1968, pp. 28–31. Sources disagree on the issue number (4 or 5). HBR had rejected the paper in 1967 as unproven. — [Wikipedia: Melvin Conway](https://en.wikipedia.org/wiki/Melvin_Conway); [Wikipedia: Conway's law](https://en.wikipedia.org/wiki/Conway%27s_law)
- **MacCormack, Baldwin & Rusnak 2012 [V]:** "Exploring the Duality between Product and Organizational Architectures: A Test of the 'Mirroring' Hypothesis", *Research Policy* 41(8):1309–1324, doi:10.1016/j.respol.2012.04.011. The hypothesis tested is that an organisation's communication and problem-solving patterns constrain the designs it produces. The paper compares loosely coupled (open-source) and tightly coupled (commercial) codebases. — [Harvard DASH PDF](https://dash.harvard.edu/bitstream/handle/1/34403525/maccormack,baldwin,rusnak_exploring-the-duality.pdf); [HBS WP 08-039](https://ideas.repec.org/p/hbs/wpaper/08-039.html)
  - [R] Finding: the loosely coupled organisations produced measurably more modular code, which supports mirroring. Not re-read this session.
- **Colfer & Baldwin 2016 [V]:** "The Mirroring Hypothesis: Theory, Evidence, and Exceptions", *Industrial and Corporate Change* 25(5):709–738, doi:10.1093/icc/dtw027.
  - The review covers 142 studies. Mirroring is common but not universal in industry and firm studies.
  - In dynamic industries, partial mirroring may work better: knowledge boundaries wider than operational ones.
  - Firms can deliberately "break the mirror" with internal modular partitions or relational contracts.
  - Open collaborative (mostly software) projects did *not* support the hypothesis. The authors attribute this to digital coordination tools.
  - Sources: [DASH PDF](https://dash.harvard.edu/bitstream/1/33785675/1/colfer,baldwin_mirroring-hypothesis.pdf); [RePEc](https://ideas.repec.org/a/oup/indcch/v25y2016i5p709-738..html)
- **Parnas 1972 [R]:** "On the Criteria To Be Used in Decomposing Systems into Modules", *Communications of the ACM* 15(12):1053–1058. Using the KWIC index example, it argues for decomposing around design decisions likely to change ("information hiding") rather than around flowchart or processing steps. Not fetched this session.
- **Baldwin & Clark 2000 [R]:** *Design Rules, Vol. 1: The Power of Modularity*, MIT Press.
  - It defines six modular operators: splitting, substituting, augmenting, excluding, inverting, porting.
  - "Design rules" are visible architecture, interfaces and tests; hidden modules sit behind them.
  - It values modularity as a portfolio of real options.
  - Not fetched this session.
- **Ousterhout [R]:** *A Philosophy of Software Design*, Yaknyam Press, 1st ed. 2018, 2nd ed. 2021.
  - "Deep" modules have a simple interface over substantial functionality; "shallow" modules have interfaces nearly as complex as what they hide.
  - It warns against "classitis" and over-decomposition.
  - This is a practitioner book based on teaching experience (Stanford CS190), not empirical research. Not fetched this session.

### Inferences
- [I] Parnas plus Simon: the boundaries should sit around the things that differ between lanes and change independently: source adapter, messaging and segment rules. The stable workflow stages (selection → contact discovery → collateral → outreach-prep → human approval) are the shared hidden modules.
- [I] Ousterhout: each shared stage should be a *deep* skill or script with a small input/output contract, such as a prospect record in and an enriched record out. Avoid many thin per-lane wrapper skills.
- [I] Conway and mirroring: the engine is built by one person and handed to PHP's IT team. Mirroring is weak evidence for any particular split. Colfer & Baldwin's software exception suggests digital tools (a repository, agents) loosen the constraint. Don't justify the lane split by org chart.

### Gaps
- Parnas, Baldwin & Clark and Ousterhout were not re-fetched; their details are recalled. The page numbers for Parnas are standard but were not checked.

## Q2. Software product-line engineering: configuration vs clone-and-own

### Takeaway
The literature treats a configurable platform (shared core assets plus explicit variation points) as the long-run optimum. Empirical industrial work shows clone-and-own is widespread and seen as rational for its simplicity and independence. Recognised adoption paths start from clones (Krueger's *extractive* and *reactive* models). With 2–3 lanes on immature workflows, cloning is defensible if it is tracked. Extract shared parts once the commonality is proven.

### Cited Findings
- **Kang, Cohen, Hess, Novak & Peterson 1990 [V]:** *Feature-Oriented Domain Analysis (FODA) Feasibility Study*, CMU/SEI-90-TR-21 (ESD-90-TR-222), November 1990, public release. — [DTIC PDF](https://apps.dtic.mil/sti/pdfs/ADA235785.pdf)
  - [R] It introduced feature models: mandatory, optional and alternative features, plus composition rules.
- **Dubinsky, Rubin, Berger, Duszynski, Becker & Czarnecki 2013 [V]:** "An Exploratory Study of Cloning in Industrial Software Product Lines", CSMR 2013, pp. 25–34, doi:10.1109/CSMR.2013.13 (Best Paper).
  - It studied six industrial product lines built by cloning.
  - Most practitioners saw cloning as favourable and natural because it is simple, readily available and gives developers independence, even though the literature discourages it.
  - It catalogues obstacles to adopting systematic reuse.
  - Sources: [PDF](https://people.csail.mit.edu/mjulia/publications/An_Exploratory_Study_of_Cloning_in_Industrial_Software_Product_Lines_2013.pdf); [IBM record](https://research.ibm.com/publications/an-exploratory-study-of-cloning-in-industrial-software-product-lines)
  - Note: the handoff names "Dubinsky et al." as the anchor. Julia Rubin is a co-author, so "Dubinsky et al." and "Rubin & Chechik" are separate papers from the same group.
- **Rubin & Chechik 2013 [V]:** "A Framework for Managing Cloned Product Variants", ICSE 2013 (NIER).
  - It proposes operators for maintaining clones: sharing features between clones, and re-engineering clones into a single-copy product line.
  - It was extended as Rubin, Czarnecki & Chechik, "Managing Cloned Variants: A Framework and Experience" (SPLC 2013), which draws on three industrial case studies.
  - The journal version (SoSyM) has seven conceptual operators. It argues you need both refactoring toward a single copy *and* better tools for living with clones.
  - Sources: [ICSE page](https://2013.icse-conferences.org/content/framework-managing-cloned-product-variants.html); [PDF](https://people.csail.mit.edu/mjulia/publications/A_Framework_for_Managing_2013.pdf); [SPLC version](https://gsd.uwaterloo.ca/publications/view/540.html); [SoSyM via Unpaywall](https://unpaywall.org/10.1007%2FS10009-014-0347-9)
- **Krueger adoption models [V, secondary sources]:**
  - *Proactive*: full domain analysis up front. Suited to mature, predictable domains, with a large upfront cost.
  - *Reactive*: build assets as needed. Cheap at the start, but retrofitting can be costly without a common architectural base.
  - *Extractive*: seed the product line from existing products.
  - The original is cited as Krueger & Clements, "Point/Counterpoint", *IEEE Software* 19(4), 2002. The original text was not read.
  - Sources: [arXiv SLR protocol 1904.01861](https://arxiv.org/pdf/1904.01861); [arXiv 1802.05173](https://arxiv.org/pdf/1802.05173)
- **Clements & Northrop [R]:** *Software Product Lines: Practices and Patterns*, Addison-Wesley, 2001 (SEI Series). It defines a product line as a set of systems sharing a managed set of features, developed from common core assets in a prescribed way.
- **Pohl, Böckle & van der Linden [R]:** *Software Product Line Engineering: Foundations, Principles, and Techniques*, Springer, 2005. It separates domain engineering (building the platform) from application engineering (deriving products), with explicit variation points and variants.
- **Apel, Batory, Kästner & Saake [R]:** *Feature-Oriented Software Product Lines: Concepts and Implementation*, Springer, 2013. It contrasts annotative variability (configuration and flags) with compositional variability (feature modules).
- [R, unverified] **Antkiewicz et al. 2014** (NIER "Flexible product line engineering with a virtual platform") proposes a continuum from ad-hoc clone-and-own to a fully integrated platform, with incremental steps between them. The search did not surface it, so it stays unverified.
- [R, unverified] The commonly cited break-even is that a platform pays off after about 3 products (Clements & Northrop; Weiss & Lai). Treat it as folklore unless a source is pulled.

### Inferences
- [I] Variant-as-configuration wins when:
  - variation is well understood and limited to parameters (source adapter, segment filters, messaging block selection);
  - shared stages change often, so a fix to one clone must reach all of them;
  - the handover team needs one place to maintain.
- [I] Clone-and-own is acceptable early when lanes are few (2–3) and the workflows are still being discovered. Abstracting too early risks wrong variation points, which is the reactive-model retrofit risk in reverse. If you clone:
  - record each clone's origin, so you know what was copied from where (Rubin & Chechik's operators assume this traceability);
  - set an explicit extraction trigger, for example the third lane or the first fix you have to repeat in two lanes.
- [I] Concrete shape for the engine:
  - one set of shared deep skills per stage;
  - per-lane config files: source adapter id, segment criteria, the `messaging.md` sections it cites, collateral variants;
  - a small feature model (mandatory: selection, contact discovery, approval gate; alternative: job-portal vs BCA-directory source; optional: collateral variants).
  - The messaging *substance* stays on Drive per repo rules; a lane config only *references* it.

### Gaps
- The originals of the Clements & Northrop, Pohl and Apel books were not consulted this session. No quantitative break-even from a primary source was confirmed.

## Q3. Organising by feature or variant vs by technical layer

### Takeaway
I found no peer-reviewed controlled study comparing package-by-feature with package-by-layer. Practitioner claims favour package-by-feature, but they are opinion. The academic backing is indirect: Parnas (group by what changes together) and the product-line view (variability belongs at the feature level).

### Cited Findings
- Practitioner opinion, not evidence: package-by-feature gives higher cohesion and less coupling between packages, and a change touches one package. The hard part is defining what a "feature" is. — [Tencent reprint](https://cloud.tencent.com/developer/article/1171581); [Vaadin docs](https://origin.vaadin.com/docs/v25/building-apps/architecture/packages); [Medium, Ferreira](https://medium.com/@cesarmcferreira/package-by-features-not-layers-2d076df1964d)
- Practitioner counterpoint (opinion): layered architecture stresses separating responsibilities, not a particular directory layout. Hybrid "package by layered feature" approaches exist. — [ProAndroidDev](https://proandroiddev.com/package-by-type-by-layer-by-feature-vs-package-by-layered-feature-e59921a4dffa)
- Hacker News and Reddit were not searched; they are lower priority than the academic sources.

### Inferences
- [I] For this engine the "features" are workflow *stages*, and the lanes are *variants* across them. The Parnas-consistent layout is:
  - organise by stage, as shared modules;
  - isolate lane variation in config and adapters;
  - do not use per-lane folders that each contain every stage, because that is clone-and-own by structure.
- [I] The exception is the source adapters (job portal vs BCA directory). They differ in substance, so each gets its own module behind a common prospect-record contract. This is Baldwin & Clark's *substituting* operator.

### Gaps
- There is no empirical study of directory organisation. Indirect evidence may exist in co-change and modularity studies (MSR/ICSME), but this session did not find it.
