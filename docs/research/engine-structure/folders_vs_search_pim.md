# Folders vs search: PIM and information architecture evidence for a shared Google Drive

Labels: **[V]** = verified from abstract/publisher/index record found in this session. **[V-sec]** = from a secondary summary, primary full text not read. **[U]** = unverified or practitioner opinion. Most points come from search-result summaries of abstracts, not from reading full papers. Check exact numbers against the primary source before quoting them outside this repo.

## 1. Do people prefer navigation over search, even with good search?

### Takeaway
Yes. In several studies people navigated folders for most retrievals and used search as a last resort. Better desktop search did not change this. People also "orienteer" in small context-guided steps even when they know the target.

### Cited Findings
- [V] Bergman, Beyth-Marom, Nachmias, Gradovitch & Whittaker (2008), "Improved search engines and navigation preference in PIM", ACM TOIS 26(4), DOI 10.1145/1402256.1402259. Two questionnaire studies: Google Desktop vs Windows XP search, and Spotlight vs Sherlock. Navigation accounted for about 56-68% of file retrievals and search for 4-15%. Search quality had only a limited effect on how often people searched. Search was mainly a last resort when the location was forgotten. — [OpenU CRIS](https://cris.openu.ac.il/en/publications/improved-search-engines-and-navigation-preference-in-personal-inf-2/); [Crossref](https://api.crossref.org/works/10.1145%2F1402256.1402259)
- [V] Teevan, Alvarado, Ackerman & Karger (CHI 2004), "The perfect search engine is not enough". A modified diary study of searches in email, files and the Web. Keyword search was used in only 39% of searches, even though participants usually knew key details of the target. "Orienteering" means narrowing the space in steps, using prior and contextual knowledge. Its benefits: less up-front specification, and context for judging results. — [MIT PDF](https://people.csail.mit.edu/teevan/work/publications/papers/chi04.pdf); [MSR](https://www.microsoft.com/en-us/research/publication/perfect-search-engine-not-enough-study-orienteering-behavior-directed-search/)
- [V-sec] Barreau & Nardi (1995), "Finding and reminding: file organization from the desktop", SIGCHI Bulletin. This combines two small studies (DOS/Windows/OS2 users and Mac users; about 22 people in total, though counts vary by source). Users preferred location-based finding because of its reminding function. They avoided elaborate filing schemes and archived little. Information fell into three kinds: ephemeral, working and archived. — [SIGCHI Bulletin copy](https://homepages.cwi.nl/~steven/sigchi/bulletin/1995.3/barreau.html). Contested by Fertig, Freeman & Gelernter (1996), who argued for logical/search retrieval — [response](https://www.cwi.nl/~steven/sigchi/bulletin/1996.1/fertig.html); Nardi's reply — [1997](https://homepages.cwi.nl/~steven/sigchi/bulletin/1997.1/nardi.html)
- [V-sec] Malone (1983), "How do people organize their desks?", ACM TOOIS 1(1):99-112. Interview/office-tour study. It distinguished "files" (titled, ordered) from "piles" (untitled), and "neat" from "messy" desks. Classifying was hard for people. Organisation served both finding and *reminding*. It recommended that systems support multiple and deferred classification. — [secondary summary, PIM blog](https://pim.famnit.upr.si/wp/?p=213); [Information Research](https://informationr.net/ir/12-2/paper293.html)
- [V-sec] Fitchett (2013 thesis, Canterbury; FileMonitor longitudinal logging) confirms search is a "method of last resort". Related papers: Fitchett, Cockburn & Gutwin, "Improving navigation-based file retrieval", CHI 2013; Fitchett & Cockburn, "An empirical characterisation of file retrieval", IJHCS 74:1-13 (2015). — [thesis listing](https://pdfroom.com/books/understanding-and-improving-personal-file-retrieval/o75XZxDzgaG); [DBLP](https://dblp.dagstuhl.de/pid/23/3957.html)
- [V-sec] Bergman & Whittaker, *The Science of Managing Our Digital Stuff* (MIT Press 2016). They frame PIM as curation. Folders remain dominant, and search, tags and group methods work less well for personal material than for public information. They propose a "user-subjective approach" (subjective importance, project classification, context) as a complement to folders, not a replacement. — [OUP/MIT Press Scholarship](https://academic.oup.com/mit-press-scholarship-online/book/22884); [Berkeley iSchool](https://www.ischool.berkeley.edu/node/7486)

### Inferences
- Sales/BD staff will mostly *browse* the Drive. Folder names and structure are the main interface. Drive search is a fallback, not the plan.
- Location also acts as a reminder. A visible "awaiting approval" place does reminding work that a search query cannot do.

### Gaps
- Primary full texts of Malone, Barreau & Nardi, and Fitchett & Cockburn 2015 were not read, so exact percentages from Fitchett are missing.
- Most of this evidence concerns *personal* files on a desktop OS. Evidence for browser-based Google Drive by non-technical staff specifically was not found.

## 2. What folder depth and breadth works?

### Takeaway
Real-world hierarchies are shallow: files sit about 3 levels deep on average. Retrieval time and success depend on both depth and folder size, so people trade the two off. Moderate depth with small, well-named folders is the evidence-consistent target.

### Cited Findings
- [V] Bergman, Whittaker, Sanderson, Nachmias & Ramamoorthy (2010), "The effect of folder structure on personal file navigation", JASIST 61(12):2426-2441, DOI 10.1002/asi.21415. 296 users retrieved 1,131 active files across 5,035 navigation steps. Mean file depth was about 2.86, and mean retrieval time about 14.76 s. Structures were shallow, with small folders containing many subfolders. 94% of files were accessed successfully. Retrieval depended on folder size and depth. Avoiding both deep and large folders was read as adaptive, and a model suggested an optimal trade-off. — [IDEAS/RePEc](https://ideas.repec.org/a/bla/jamist/v61y2010i12p2426-2441.html); [TAU PDF](https://www.tau.ac.il/education/muse/publications/101.pdf)
- [V-sec] A later CHI 2012 study by the same group (n=289), "How do we find personal files? The effect of OS, presentation & depth on file navigation", found that depth did *not* affect the duration of each step. The cost of depth comes from the number of steps, not slower clicks. — [CRIS IUCC](https://cris.iucc.ac.il/en/publications/how-do-we-find-personal-files-the-effect-of-os-presentation-amp-d-2/)
- [U] An IT planning guide recommends keeping structures flat, under about 5 levels. — [EWU Freshservice](https://ewu.freshservice.com/support/solutions/articles/10000066059)

### Inferences
- Target 2-3 clicks from the shared drive root to any item a salesperson acts on, for example Drive > Lane > Status/Batch > file. Avoid both very deep trees and a single folder holding hundreds of loose files.
- These results are observational. Shallow is what people *choose*, and no study experimentally shows it is faster.

### Gaps
- No experimental optimal breadth number was found for shared or team drives.

## 3. Shared / group information management

### Takeaway
Shared repositories are harder to retrieve from than personal ones: failure is roughly double in one study. This is because the structure reflects someone else's mental model. Users rarely name the problem and cope through ad-hoc coordination. Explicit conventions and a single owner of the structure matter more in shared drives than in personal ones.

### Cited Findings
- [V-sec] Berlin, Jeffries, O'Day, Paepcke & Wharton (INTERCHI 1993), "Where did you put it? Issues in the design and use of a group memory", pp. 23-30. Bibliographic details are confirmed. Its content was not retrieved in this session. — [DBLP INTERCHI 93](https://vldb.org/dblp/db/conf/chi/chi1993c.html)
- [V-sec] Bergman, Israeli & Whittaker (2020, JASIST 71(12):1424-1438) compared shared repositories (GIM) with emailed attachments (PIM). GIM retrieval failure was about double that of PIM, and PIM scaled better. — [IDEAS/RePEc](https://ideas.repec.org/a/bla/jinfst/v71y2020i12p1424-1438.html)
- [V-sec] An Open University of Israel study (n=289; author not confirmed in this session) found only 10% of participants spontaneously raised the "shared organization problem". The main coping strategy was ad-hoc coordination. An earlier study of small San Francisco organisations found simple strategies were enough. — [OpenU Chais 2021 PDF](https://www.openu.ac.il/Lists/MediaServer_Documents/innovation/chais/2021/c2_2.pdf)
- [V-sec] Massey et al. (2014) are reported as finding that participants did *not* have problems retrieving shared files. This conflicts with Bergman's results. — cited in [BIU thesis](https://is.biu.ac.il/sites/is/files/thesis/Tamar%20Israli_eng.pdf)

### Inferences
- Have one owner (the engine) define the structure, and stop staff creating ad-hoc folders. Write the convention down in a short README at the drive root.
- The PIM-vs-GIM gap suggests also *pushing* items to approvers (a notification or digest linking to the file), rather than relying only on browsing.

### Gaps
- Berlin et al. 1993 findings were not retrieved. Voida/Edwards-type shared-folder conflict studies were not located. Evidence on naming-convention compliance in teams was not found.

## 4. Information architecture: by task/audience vs by type; status in folders vs in files

### Takeaway
IA theory names task and audience as "ambiguous" schemes, which take more work to design but are often more useful than exact schemes. Mixing schemes at the same level confuses users. No academic study on folder-as-status versus status-field was found. Practitioner advice favours encoding lifecycle status at drive or folder level and keeping file names for search and versioning.

### Cited Findings
- [V-sec] Rosenfeld & Morville describe two kinds of organisation scheme. Exact schemes (alphabetical, chronological, geographical) are easy but require knowing the name. Ambiguous schemes (topic, task, audience, metaphor, hybrid) are harder to maintain but often more valuable. Blending schemes at one level invites confusion. — [IA for the WWW ch.3](https://files.znu.edu.ua/files/comp.books/books/information_architecture_for_WWW/infoarch/ch03_02.htm); [Computerworld excerpt](https://www.computerworld.com/article/1683218/organizing-web-sites-and-intranets.html); [SitePoint thread quoting book](https://www.sitepoint.com/community/t/mixing-organization-schemes/32176)
- [V-sec] Bergman & Whittaker's "subjective project classification" principle says items should be grouped by the project they belong to, not by technical type. — [OUP](https://academic.oup.com/mit-press-scholarship-online/book/22884)
- [U, vendor docs] Google's guidance is one shared drive per team or project. Finished work goes into a read/comment-only repository, and status such as [Archive] can be signalled in the drive name. — [Google Workspace help](https://support.google.com/a/users/answer/9308936)
- [U, opinion] Folder names should be understandable without the hierarchy around them. People dislike long chains of nested folders. — [TechRepublic](https://techrepublic.com/article/how-to-organize-and-name-folders-and-files-in-google-drive)
- [U, vendor blog] Organise by stage of work, not file type. Beware "folder drift". Another vendor recommends type, topic, status and date in file names. Status in names tends to go stale (this last point is an inference in the summary). — [folderpal](https://folderpal.io/articles/google-drive-folder-structure-best-practices); [Pics.io](https://blog.pics.io/google-drive-organization-tips)
- Card sorting: no source was retrieved in this session. [U] It is standard IA practice for checking category labels with real users.

### Inferences
- Top level by lane (task/audience: Prospects, Briefs, Contacts, Reports). Within a lane, one consistent scheme, such as status (To review / Approved / Sent) or date batch, but not both mixed at one level.
- Status as folder location gives reminding value (an "approve me" inbox, see Barreau & Nardi), and it is easy for non-technical staff. Its risks are that moving files can break links and lose the audit trail, and that state can drift. A hybrid is safer: a "To review" folder as the queue, plus the authoritative status recorded in a tracker sheet or file field the engine writes. Treat this as a design inference, not tested evidence.
- Use dated, self-describing file names (e.g. `YYYY-MM-DD_lane_subject`) so that search, the fallback, still works.

### Gaps
- No peer-reviewed study comparing folder-moves against status metadata for workflow state was found. No Reddit or HN threads came up in the search; the practitioner material is vendor/IT pages only.
