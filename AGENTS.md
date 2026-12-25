# Robot book

A Quarto book about the robot activity in Novedu: an introduction and five exercises, one chapter each. Exercise 1 is the tutorial; the others follow one by one after Rainer's feedback. The model for setup and form is the Creative Coding 2 book (`~/github/ddp-second`, repo `ddp-ts-oop-course`). The activity itself is in `~/github/chat-prototype`: `docs/robot.md` and `lib/robot/`.

- **Readers** are teenagers and young adults, with English as their second language. The chapter `for-teachers.qmd` at the end is for teachers. Load the skill `student-technical-writing` before writing, and run its whole audit, including the read-aloud pass, before showing a text. Write connected, plain sentences that say why ("because", "so"), no slogans or strings of clipped sentences. American English, but "metres", because the app says so.
- **The lesson behind every exercise:** the student's prompt drives the agent. The book never hands out the solving prompt, only the questions it has to answer. An activity supplies no `AGENTS.md`; the file `AGENTS.md` first appears in the exercise that teaches it, never in the introduction.
- **Learning by doing:** the introduction holds only what students need to start the first mission. Theory goes into the exercise where they need it.
- **The agent's memory:** at a mission's start it forgets everything but the prompt and the files. Every exercise has to respect that. Only `AGENTS.md` reaches it automatically, it opens other files when it is told to.
- **An exercise is a series of missions**, each with a numbered badge, one new insight, and what the student will see. Hints are for combining, never for new information.
- **Play every exercise with the activity's real model before publishing it**, several times per message, and describe only what happens reliably. Say what to do when a run goes differently.
- **Files:** the layout follows the Creative Coding 2 book. Part folders `00x0-<part>/` hold the chapters `00x0-<chapter>.qmd`, next to each its activities as `<chapter>-robot.yaml`, `<chapter>-quiz.yaml` or `<chapter>-tutor.yaml`, and the part's `images/`, where a picture's name starts with the chapter's name.
- **Activities:** `robot-activities.yaml` lists every activity under a key, and `{{< robot <key> title="..." >}}` makes the box from it. `npx @novedu/cli@latest codes sync robot-activities.yaml` creates codes on PROD and writes `robot-activities.lock.yaml`; Novedu reads the YAML files from this repository on GitHub, so push first. Creating codes needs Rainer's OK.
- **Pictures** are screenshots of the real app without the page header, not sketches.
- **Build:** `quarto render` writes the HTML book and `book.pdf` to `_output/`.
