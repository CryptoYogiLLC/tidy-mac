# Building a Mac app in Blood with a coding agent

Chocka Swamy, CryptoYogi LLC · 27 December 2026

## Summary

Over the Christmas weekend I set aside a few hours to explore Blood, a programming language released only weeks earlier, by building something I needed. I directed Claude Code, a coding agent, and about three hours after downloading the compiler I had a working Mac tool public on GitHub. The tool, [tidy](https://github.com/CryptoYogiLLC/tidy-mac), finds what is filling a developer’s disk and helps remove leftovers. It has a terminal screen, a Mac window, 88 automated tests and about 4,300 lines of code outside those tests.

Three lessons matter most:

1. **Blood suits coding agents well.** Its documentation ships with the compiler, checks finish in seconds, and most error messages say what to write instead.
2. **The compiler catches code mistakes, not wrong ideas.** It stopped 14 ownership errors before the program ran. It accepted a wrong size field, a mouse wheel that did nothing and 15 safety flaws.
3. **Independent review was essential.** All 76 tests passed when a second agent showed that scanning a hostile repository could run its code. Its next pass found more gaps in the fixes.

I would use Blood again for small internal tools. It is pre-alpha, so I would not yet use it for software that customers depend on.

I wrote this for people who plan to use Blood with a coding agent. I chose the problem, tried each version, asked for changes and approved what was published. Claude Code wrote the code and helped me draft this paper from the session’s logs. Where I say “we”, I mean the two of us.

## Why Blood, and what I built with it

I wanted to test Blood on a real problem, not a benchmark. Blood is a compiled language released by Anomaly in December 2026. It aims for memory safety without a garbage collector and makes each function declare what it can access and how it can fail.

Claude Code first suggested a model checker, then a search tool for agent conversations. Neither was what I was after. The idea I chose came from my daily work. I run several coding agents on one Mac, and they leave behind Git worktrees, clones, containers and scratch folders. I could no longer tell which were safe to delete.

That made a demanding test. The tool had to read millions of files quickly, run other programs in parallel, stay responsive, and never delete the only copy of someone’s work.

```mermaid
flowchart LR
  mac["The Mac<br/>files, Git, Docker, programs"] --> probe["Probe<br/>looks, never changes"]
  probe --> rules["Rules<br/>safe, check or keep<br/>no system access"]
  rules --> person["Person<br/>ticks, reads the commands, confirms"]
  person --> remover["Remover<br/>checks each item again"]
  remover --> trash["Trash<br/>folders can be put back"]
  remover -. looks again .-> probe
```

*The rules that decide what is safe cannot touch the machine.*

Blood enforces the key boundary. Files that decide what is safe declare no access to the system, so adding a file read or a command there without declaring it is a compile error:

```
[check] rejected service_wiring: this call needs `std.sys.Fs`, which the
enclosing definition does not hold — write `needs { std.sys.Fs }` on it,
or provide it at the root
```

## How the agent learned the language

Claude Code could not rely on memory, because Blood had been public for only about two weeks. I asked it not to rush in, and to study what the language does well and badly before writing any code. The reading took under three minutes of agent time and shaped everything after it.

1. **Pin one version.** We downloaded Blood 0.0.25 and its published checksums, and kept that version throughout. Seven releases came out between 22 and 27 December, so “latest” would have been a moving target.
2. **Read the guide inside the release.** The archive includes `share/skill`, a set of guides written for coding agents. It covers language rules, ownership, effects, testing, packages, performance and, most usefully, common traps. It matches the compiler version exactly.
3. **Ask the compiler.** `blood guide` prints topics, `blood map --sig '<pattern>'` searches function signatures and `blood show <name>` prints a definition. These replaced web search.
4. **Study a similar program.** The Blood repository includes `bdu`, a disk usage tool. Its approach showed us the fast directory-listing call to use.
5. **Prove the setup with something tiny.** A first test ran in 1.5 seconds, and in 0.006 seconds when repeated from cache.
6. **Start with code that needs no system access.** The rules for judging worktrees compiled and passed all 9 tests on the first attempt.

One habit still caused trouble. When Claude Code guessed a name from Rust or another language, it was often wrong. Looking it up first was faster every time.

## The build, in order

Everything below happened on 27 December 2026 (US Eastern time), including the time I took to try each version and reply.

| Time | Stage | Passing tests | What it taught us |
| --- | --- | --- | --- |
| 11:04 | Compiler downloaded, guides read | 0 | Read before writing |
| 11:06 | Rules for judging worktrees | 9 | Code with no system access is the easiest start |
| 11:29 | First read-only version | 33 | Compare results with a trusted tool |
| 11:53 | Clickable terminal screen | 41 | Draw first, work later |
| 12:09 | Selection, review and removal | 55 | Check each item again just before removing it |
| 13:03 | Mac window and a brief for other agents | 62 | Test the real window, not only its logic |
| 13:41 | Whole-disk scan and dashboard | 76 | Passing tests do not prove safety |
| 13:55 | Fixes from the first safety review | 86 | Turn each attack into a test |
| 14:01 | Fixes from the second safety review | 87 | Have the fixes reviewed too |
| 14:12 | Public on GitHub | 87 | A fresh machine finds what yours hides |
| 15:01 | GitHub’s checks pass | 87 | Hosted Macs can be scarce |
| 17:40 | Demo recorded for the README | 88 | Using the whole product still finds bugs |

**The first version felt broken.** It did all its work before drawing anything, which took about a minute, so I was left looking at a blank screen. I asked for it to open at once and run each job only when I clicked. The next version opened in under a tenth of a second and showed results as they arrived.

**The second version was hard to navigate.** I could not tell what the number keys meant, because the tabs carried no numbers, and some items stayed hidden until I reached for the mouse. We numbered the tabs, added arrow keys and showed everything first. The automated tests had not caught this; using it did. I also asked to select items and remove them safely from inside the tool.

**Then I asked for a Mac window.** It reused the terminal’s state and rules. Only drawing and input were new, at about 400 lines, which kept the safety behaviour the same in both.

**Using it showed me what was missing.** My free space was dropping, and the tool could not see loose folders outside my projects. I asked for a scan of any folder or the whole disk, with a dashboard up front.

**Recording the demo found one more bug.** The dashboard's **Find space to free** button reported "0 safe" when five worktrees were safe, because the verdicts were only worked out while the Worktrees page was open. It erred on the cautious side, and all 87 tests had missed it. The fix came with a test that first failed.

![tidy finding and clearing leftovers](images/demo.gif)

## Language and toolchain problems, and their fixes

The compiler reported 68 distinct errors in our code. Most were quick to fix because the message named the line and usually the remedy.

| Kind of error | Count |
| --- | ---: |
| Wrong names or types | 39 |
| Ownership | 14 |
| Access not declared | 6 |
| A failure left unhandled | 6 |
| Closures | 3 |

### Refused by the compiler

| Problem we hit | What fixed it |
| --- | --- |
| Text cut from a longer string (`s[a..b]`, `.trim()`) was kept after the original was gone | Add `.clone()` to keep a copy. `.to_owned()` is refused on `str` |
| A value was used after being handed to a function | `.clone()` it before the move, or move it at its last use |
| `["a", "b"].contains(x)` does not exist | A bare list is a fixed array. Write `let known: Vec<str> = [...]` |
| A bare `0` or `'q'` had no type | State the type on the variable, for example `let n: u64 = 0` |
| `str.find` can fail, and the failure was ignored | Handle `NotFound` once, in a small helper that returns an `Option` |
| A closure that uses outside variables could not be stored in a variable | Pass it straight to the call, or write a function |
| Environment variables could not be read inside a service shared by parallel workers | Read them once at startup and pass the values in |
| Window calls were refused from a background worker | Let workers fill a channel, and have the window poll it |
| Two unrelated files, one of them a test, used the same top-level name | Names are shared across the whole namespace, so rename one |

Blood also fills in `$name` inside strings, which broke the shell script in one of our tests. The error said what to do: write `$$name` for the literal text.

Two of these patterns cover many of the fixes:

```
fn after(line: str) -> str { line[3..].clone() }

fn place_of(s: str, what: str) -> Option<u64> {
    let r = try s.find(what)
    if r is .Ok(i) { .Some(i) } else { .None }
}
```

### Accepted by the compiler, but wrong

These cost more time, because nothing pointed at them.

| Problem we hit | How we found it | What fixed it |
| --- | --- | --- |
| We read a file’s apparent length instead of its space on disk. The fields are `asize` and `dsize` | Totals did not match `du` | Use `dsize`; six sample folders then matched `du` |
| The mouse wheel did nothing in the window. `v.on_input` was called inside the container | A test on the window, after real scrolling failed | Call it just after the container closes |
| Docker looked absent when the app was opened from the Dock, because the search path is shorter there | Running with a minimal environment | Look for each program in known folders. Never read “not found” as “nothing running” |
| Almost every worktree looked recently used, because Git’s housekeeping rewrites its log files and changes their dates | The results were implausible | Read the time written in the log’s last line, not the file’s date |
| Running 16 Git checks at once was no faster than 8 (24 seconds each) | Timing 4, 8 and 16 workers | Turn off Git’s own extra threads. In a separate test of 119 worktrees, that cut the time from 14.3 to 12.5 seconds and system processor time by more than half |

### Toolchain friction

- **Cache location:** Blood refuses a cache folder inside the project, so keep the compiler and its cache outside the repository.
- **Fresh clones:** run `blood pkg fetch` before anything else, or the locked packages are missing.
- **Formatting:** version 0.0.25 has no formatter, although `blood lint` is useful. It flagged a test that checked nothing.
- **Size:** the compiler, packages and caches took 870 MB. The finished program is 3.4 MB.

## What the safety reviews found

I did not want to publish the code until it was secure. With all 76 tests passing and no lint findings, we had a separate agent try to break the tool. It found 15 problems, three serious enough to stop the release. We fixed them and asked it to attack the fixes. Five were only partly fixed, and it found two new problems.

**The most important finding: Blood’s permissions stop at the edge of the program.** They limited what our code could do. They did not limit Git, which our code started. A repository’s own settings can tell Git to run a program, so scanning a hostile folder ran the attacker’s script.

| What the reviewer showed | What changed |
| --- | --- |
| A repository’s file monitor setting ran a script during a scan | Every Git call now overrides the file monitor and hooks. Repositories with their own filters or merge drivers are not inspected |
| The same attack still worked through a linked worktree and a merge driver | The main repository is checked too, not just the folder being scanned |
| Edits hidden from Git (`skip-worktree`) were called safe and deleted | Hidden edits are now looked for, and block “safe” |
| Small repositories inside caches or ignored folders were missed | Every repository is recorded, whatever its size |
| All copies of one project could be offered as safe at once | One copy is always kept |
| A folder that changed after review could still be removed | Contents, sizes and dates are compared again just before removal |
| Folder names with accents or emoji hid programs still using them | A fixed UTF-8 setting, and escape codes decoded |
| Notes or keys in a build folder could be deleted for good | Folders and worktrees now go only to the Trash |

The last change was the best one. Instead of adding rules to make permanent deletion safer, we removed it for folders and worktrees.

We had already found one serious flaw ourselves. The first version called 80 worktrees safe, but half held ignored folders that Git deletes without warning. The tool then moved those 40 to “check first”.

The reviewer’s attacks are now tests. They build real repositories in a temporary folder and run the real checks against them. The final round of fixes passes those tests, but the reviewer has not examined it again.

There was also a lesson about timing. I had already used the tool to remove 40 worktrees and 194 branches from my own Mac before these reviews. An audit found no sign of lost work, but the review should have come first.

## Packaging and publishing

The program worked on my Mac and failed at once on GitHub’s. Both causes were in our setup, not in Blood or the tool.

1. **Build the app.** `blood build` makes one program. A short script wraps it in a standard Mac app folder and signs it for local use. It is not notarised by Apple, so we publish source code, not a download.
2. **Clean the repository.** We moved the compiler out, removed machine-specific defaults, and searched for secrets, personal names and private project names.
3. **Correct the README.** The reviewer checked each claim against the code, and several were false. We fixed the code or the sentence, and added a Limits section.
4. **Settle the details.** I approved the name, licence, owner and commit email before anything went public.
5. **Set up checks.** The workflow pins the Blood version, its checksum and the checkout action. It then runs check, lint, tests and the app build.
6. **Fix what the clean machine found.** The Blood archive has no top-level folder, so our script looked for the compiler in the wrong place. Rehearsing from a fresh clone then showed that `blood pkg fetch` was missing from both the workflow and the README.
7. **Wait for a machine.** Two runs ended because GitHub had no free Mac. A retry passed every step in under two minutes.

Rehearse from a fresh clone before the first push. That would have caught both of our mistakes.

## How Blood performed

Blood was fast to run and fast to work in. Its main cost is its age.

| Area | What we saw |
| --- | --- |
| Disk scanning | About 28 seconds to size 9 million files. `du` took 142 seconds, or 44 with eight copies running |
| Whole disk | 16.6 million files in 1 minute 50 seconds |
| Accuracy | Matched `du` on all six folders sampled |
| Program size and memory | 1.7 MB for the terminal version, using about 163 MB of memory |
| Feedback speed | Checks and tests usually took seconds, and unchanged tests were cached |

**What helped an agent most**

- **Errors that teach.** Messages usually gave the line, the reason and the replacement code.
- **Visible effects.** A function’s signature shows what it can access and how it can fail, so an agent can judge it without reading the body.
- **Replaceable services.** Tests can swap the real machine for a fake one, which made removal logic testable without risk.
- **One toolchain.** Testing, linting, packages, terminal screens and windows all come from the same project.

**What held us back**

- **Little prior knowledge.** Claude Code had to look up names that it would simply know in Python or Rust.
- **Some misleading hints.** One hint discussed `.to_owned()` when `.clone()` was the answer, and could be read as advice to drop the copy.
- **Silent mistakes in the window toolkit.** An input handler in the wrong place gave no warning.
- **Rapid change.** Blood promises no compatibility before version 1.0. We have not tested an upgrade.
- **Unaudited security libraries.** Blood’s own guide says its cryptography and TLS are not for production.

Blood fits command-line tools, file and text processing, and small desktop utilities used by people who can rebuild them. I would wait before using it for customer-facing services, anything that relies on its encryption, or projects that several teams must maintain.

## A playbook for your first Blood project

1. **Choose a small, real tool** whose results you can check against something you trust.
2. **Pin the Blood version** and verify its checksum. Keep the compiler and cache outside the repository.
3. **Have the agent read the shipped guides first,** especially the traps file.
4. **Write the rules first,** with no system access. Put all reading in one service and all changes in another.
5. **Give each service a fixed list of commands** it may run, and treat every program it starts as outside Blood’s protection.
6. **Treat unknown as unsafe.** A failed or missing check should never lead to deletion.
7. **Compare real output** with an established tool before trusting it.
8. **Break a rule on purpose** and confirm that a test fails.
9. **Drive the finished program** with real clicks, keys and scrolling, and use it yourself early.
10. **Bring in a second agent to attack it,** give it the code and not your conclusions, then have it attack the fixes.
11. **Rehearse from a fresh clone** before publishing.

These instructions can go straight into your agent’s project file (`CLAUDE.md` or `AGENTS.md`):

```
This project uses Blood 0.0.25. Do not rely on memory for its syntax or library names.
- Before writing code, read share/skill/SKILL.md in the Blood release, then
  references/language.md, references/traps.md and references/errors.md.
- Look names up with `blood map --sig '<pattern>'` and `blood show <name>`. Do not guess.
- While editing, run `blood test`. Before finishing, run `blood check`, `blood lint`
  and `blood build`.
- s[a..b] and .trim() borrow. Use .clone() to keep the text.
- Annotate lists as Vec<T>, and give bare numbers a type.
- In strings, $name is filled in. Write $$name for the literal text.
- Code that decides must not declare `needs`. Keep system access in the service files.
- A compiler pass does not prove the result is right. Check output against a trusted tool.
- Never test deletion on real data. Use a temporary folder and stand-in programs.
```

## Limits of this evidence

This is one project, which I built with one coding agent on one Apple Silicon Mac in one day.

- **Speed:** each timing is from a single run on a busy machine, and disk caching was not controlled. The 28 seconds is the difference between a run with sizes and one without.
- **No comparison build:** we did not write the same tool in Rust, Go or Swift, so I cannot say Blood was quicker to develop in.
- **Refusal counts:** they come from the session’s logs. Some output was cut short, so 68 is a minimum.
- **Untested parts:** removing real Docker containers, clearing the npm and pnpm caches, and the folder chooser.
- **Version:** everything here describes Blood 0.0.25 and may change quickly.

## Sources

- [tidy source code, limits and safety rules](https://github.com/CryptoYogiLLC/tidy-mac)
- [Blood repository](https://github.com/anomalyco/blood) and [the 0.0.25 release](https://github.com/anomalyco/blood/releases/tag/v0.0.25), including the guides shipped in its archive
- Logs of the build session, including compiler output, test runs and both review reports (not published, because they contain private folder names)
