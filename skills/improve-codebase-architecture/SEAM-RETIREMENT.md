# Seam retirement

A **seam retirement** ends the use of one testing seam. Its tests move to the testing seam that survives, or are deleted once a break check proves the surviving seam covers them. The user picks every seam retirement. A seam retirement exists only when a spec names it, such as the spec a seam survey publishes or a spec that removes a listed testing seam.

## The ticket

Each seam retirement is one ticket, so it can be reviewed and merged alone. Its effort level is `high`.

- Its testing line names the surviving testing seam, where the procedure writes any new test, and ends with `Retires:` and the retired testing seam. The `to-tickets` skill gives the line's form.
- Its body holds a `## Seam retirement` section with the text under `## Procedure` below, copied word for word. An implementer gets only its ticket and its brief, so the procedure reaches it through that section.
- When the retired testing seam is listed in `TESTING-SEAMS.md`, the spec names the seam entry's removal, and the ticket removes the seam entry in the same change that deletes the last test under its path. A listed testing seam leaves the testing seams file by the same approved route it entered by.

## Procedure

This ticket retires the testing seam its testing line names after `Retires:`. Handle each test at the retired testing seam in turn, and delete a test only by these steps:

1. **Break check.** Break the behaviour the test guards, with the smallest change to the code that makes it wrong, and run the tests at the surviving testing seam.
2. **A surviving test fails.** Restore the code, and delete the lower test.
3. **No surviving test fails.** Write the case at the surviving testing seam, using its seam builder, and watch it fail on the same break. Then restore the code, and delete the lower test.

A test whose behaviour you can't break, or whose case the surviving testing seam can't observe, stays where it is. Stop and report it.

Your report lists each deleted test beside the surviving test that failed for it in its break check, and says which surviving tests you wrote in step 3. Every test the diff deletes is on that list.
