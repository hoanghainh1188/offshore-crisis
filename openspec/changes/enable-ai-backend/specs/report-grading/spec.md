## ADDED Requirements

### Requirement: Shipped grade address
The shipped AI data file SHALL set `grade_url` to
`https://offshore-crisis-backend.vercel.app/grade-report`, on the same host as
`backend_url`, so a released web build sends a submitted report to the production grader.
Automated tests SHALL NOT send requests to this address.

#### Scenario: Shipped grade address
- **WHEN** the shipped AI data file is loaded
- **THEN** `grade_url` uses `https://`, has the same host as `backend_url` and the path
  `/grade-report`

#### Scenario: Tests grade offline
- **WHEN** the GUT suite runs and a test submits a report without setting its own AI config
- **THEN** no grade request is sent and the grade has source `keywords`
