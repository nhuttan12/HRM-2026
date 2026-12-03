# HRM backend

The backend uses SQL Server as the source of truth. SQL changes are versioned in `../Script/`; EF models are generated from the installed schema. The authentication implementation is a work in progress and requires integration and security testing before deployment.

The schema includes permission definitions, role-permission grants, and assignments of users to candidates and recruitment batches. Candidate and recruitment API actions listed below enforce role grants; assigned-record scopes are not implemented. Assignment records do not grant access. Self-registered users have no roles; assign roles separately. Only Admin can manage permission grants and Admin retains all access as a recovery role.

Application-wide service and middleware registration is grouped in `Infrastructure/`. Feature-specific authentication configuration and CSRF middleware live in `Features/Auth/`, while shared stored procedure access is registered in `Common/Data/`.

## Setup

1. Run `../Script/create-hrm-database.sql` to create missing recruitment and authentication tables. Existing tables are not altered; use a versioned SQL migration for changes to existing table schemas.
2. Restore packages: `dotnet restore`. EF tooling version 10.0.12 is required for the command below.
3. Store environment-specific settings with User Secrets (replace placeholders locally; do not commit secrets):

```powershell
dotnet user-secrets set "ConnectionStrings:Hrm" "Server=localhost\SQLEXPRESS;Database=HRM_2026;Trusted_Connection=True;TrustServerCertificate=True"
dotnet user-secrets set "Authentication:Issuer" "hrm-api"
dotnet user-secrets set "Authentication:Audience" "hrm-client"
dotnet user-secrets set "Authentication:SigningKey" "<random secret of at least 32 UTF-8 bytes>"
dotnet user-secrets set "Cors:AllowedOrigins:0" "http://localhost:4200"
```

Generate the signing key securely; use a secrets manager outside development. Use HTTPS for the API because the cookies are Secure. The origin must match the Angular origin exactly. `SameSite=Strict` requires the frontend and API to be same-site; cross-site deployment needs a deliberate cookie and CSRF design.

4. Set `HRM_CONNECTION_STRING` in the local `.env` file (copy `.env.example` if needed). The file is ignored by Git. Generate entity classes and context from the real database:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\scaffold.ps1
```

In Development the API also reads `.env`; User Secrets, process environment variables and command-line arguments override it. `HRM_CONNECTION_STRING` maps to `ConnectionStrings:Hrm`. Outside Development, configure the application through environment variables or a secrets manager. Scaffold only after applying the schema scripts. Generated files may be overwritten on regeneration; do not edit them directly. Review the diff before using `--force`. The generated context is not yet registered or used by application features.

5. Run `../Script/script.sql` against the `HRM_2026` database to install the application stored procedures. After that, the API calls these procedures through the injected stored procedure executor.

6. For local development only, run `../Script/init-user.sql` to add the sample accounts `admin`, `hr01`, `hr02`, `hrlead`, and `manager01`. Their initial password is `HrmDev@2026!`. Each password is stored as an independently salted ASP.NET Core Identity hash. The script only creates missing accounts; it does not reset existing passwords or role assignments. Do not run this sample seed in production.

7. For an existing installation transitioning from hard-coded role policies, apply `../Script/migrations/20261202-seed-existing-role-permissions.sql` once. It preserves the former HR and HiringManager access and refuses to run when grants already exist. For an installation with existing grants, reconcile the new policy explicitly before deploying. Run `script.sql` before starting the new API.

## Authentication flow

- `GET /api/auth/csrf` returns a request token in `data.requestToken` and its header name in `data.headerName`, and sets an antiforgery cookie. Send credentials with cookies enabled.
- `POST /api/auth/register` accepts `{ "userName": "...", "password": "..." }`, requires the CSRF header, and creates an account without roles. The trimmed username is limited to 256 characters and the password must contain 12–1024 characters and not be whitespace only. A duplicate username returns HTTP 409. Registration is public and does not verify employment or notify an administrator; role assignment remains a separate administrative process.
- Send the token in `X-CSRF-TOKEN` when calling `POST /api/auth/login` with `{ "userName": "...", "password": "..." }`. A successful login sets a Secure, HttpOnly, SameSite=Strict JWT cookie. Fetch a new CSRF token after signing in.
- `GET /api/auth/me` returns the current user and roles in `data`. `POST /api/auth/logout` revokes the server-side session and deletes the cookie; send the CSRF header. Fetch another CSRF token after logout.
- JWT expires after 30 minutes; there is no refresh-token flow. The database session and current roles are checked on every authenticated request.

Use `IStoredProcedureExecutor` through dependency injection for parameterized stored procedures. Its query method maps the first result set and exposes output parameter values after the reader closes. It does not currently support shared transactions or multiple result sets. Authentication dependencies are registered by `AddAuthFeature()`.

## Direct recruitment batch creation

`POST /api/recruitment-batches` requires `RecruitmentBatches.Create` (or Admin) and a current CSRF token. Supply `code`, `name`, `position`, a positive `quantity`, `startDate`, `endDate` and optional `experienceYears` (nonnegative, up to two decimal places). The end date cannot precede the start date. A successful call returns HTTP 201 and the created batch in the response envelope; an existing code returns 409. The procedure creates a direct batch with status `Đang mở` and records the signed-in user as its creator and opener. Requirements for skills, degrees and certificates are not included.

In Development, Swagger UI is available at `https://localhost:7206/swagger` with the HTTPS launch profile. Get a CSRF token, log in, get a fresh token and pass it in `X-CSRF-TOKEN` to try the creation endpoint. To run the local integration check with an existing development account, use PowerShell 7:

```powershell
pwsh -File scripts/verify-recruitment-api.ps1 -Password '<development password>'
```

The check creates a uniquely named test batch and deletes that batch afterward.

## Recruitment proposals and batches

`GET /api/recruitment-batches` and `GET /api/recruitment-batches/proposals` return the current lists. `POST /api/recruitment-batches/proposals` accepts the same basic fields as direct creation and creates a proposal in `Chờ duyệt` status. `POST /api/recruitment-batches/from-proposal` accepts `proposalId` and a new batch `code`. It atomically creates the batch from a pending proposal and marks the proposal `Đã duyệt`; duplicate batch codes and proposals already opened return 409, and missing proposals return 404. GET requires `RecruitmentBatches.Read.All`; POST requires `RecruitmentBatches.Create` and CSRF. Admin bypasses these action checks. Apply `../Script/script.sql` after updating the API. The lists currently return all records without server-side pagination. Run `pwsh -File scripts/verify-recruitment-workflow.ps1 -Password '<development password>' -BaseUrl https://localhost:7207` against a development server; it deletes its own uniquely named test records.

## Recruitment tracking

Apply `../Script/script.sql` and then `../Script/recruitment-tracking-procedures.sql` to the development database. The board lists candidates linked to an open recruitment batch, adds candidates, moves them between stages and updates interview-round statuses. Adding an application creates screening and interview rounds with no interviewer or date yet. The board and rounds are stored in SQL; ordering within a stage is not persisted. Existing applications without interview rounds continue to show an empty list.

`GET /api/recruitment-batches/{batchId}/tracking/candidates` and `GET /api/recruitment-batches/{batchId}/tracking/candidates/{candidateId}/rounds` require both `RecruitmentBatches.Read.All` and `Candidates.Read.All`. Adding candidates, moving a stage and updating a round additionally require `RecruitmentBatches.Write.All` and CSRF. Admin bypasses permission grants. Grant the write permission to appropriate roles in the role-permissions page; existing grants are not changed automatically. Write operations reject closed batches, duplicate applications and stale stage or status updates. No assigned-record scope is implemented.

Run `sqlcmd -S '.\SQLEXPRESS' -d HRM_2026 -E -b -f 65001 -i ../Script/verify-recruitment-tracking.sql` for a transactional SQL check. `pwsh -File scripts/verify-tracking-api.ps1 -Password '<development admin password>'` checks authentication, CSRF, API and SQL together and removes its uniquely named test records; use only with the local development database.

## Candidate negotiation and onboarding

Apply `../Script/migrations/20261202-candidate-negotiation.sql` and `../Script/migrations/20261202-negotiation-response-audit.sql`, then `../Script/recruitment-tracking-procedures.sql`, `../Script/candidate-negotiation-procedures.sql` and `../Script/script.sql`. The migration introduces a basic `Employee` table; reconcile any pre-existing employee schema before applying it. Schedule fields are edited in the interview-round dialog. The board shows the current stage's interviewer/date when available, otherwise the most recent populated round.

The **Đàm phán ứng viên** tab lets an authorized recruiter preview and send an invitation only after all interview rounds are passed and the candidate is in the `hired` stage. The preview is read-only and comes from the same template as the actual email; the personal link is generated at send time. The backend refuses to send if the reviewed recipient or content has changed. The email addresses the candidate by name and contains an HTTPS link valid for 14 days. Opening the link alone does not record a response: the candidate must select accept or decline. The random, single-use token is stored only as a hash. The tab also lets an authorized recruiter record acceptance or refusal manually, including before email is sent; this is explicitly labeled as a manual entry, records the actor, and does not claim an email was sent. A manual response supersedes an outstanding confirmation link. An accepted candidate can be onboarded once, producing an employee record copied from the candidate. Sending and recording a response require the existing tracking permissions; onboarding additionally requires `Employees.Create`, which an Admin must grant explicitly. Existing role grants are not changed.

Email is not configured by default. For local development copy the email keys from `.env.example` into the ignored `.env`, or set the following values with User Secrets or a secrets manager, then restart the backend:

```powershell
dotnet user-secrets set 'Email:SmtpHost' 'smtp.gmail.com'
dotnet user-secrets set 'Email:SmtpPort' '587'
dotnet user-secrets set 'Email:SmtpUser' '<smtp-user>'
dotnet user-secrets set 'Email:SmtpPassword' '<smtp-password>'
dotnet user-secrets set 'Email:From' '<sender-email>'
dotnet user-secrets set 'Email:PublicAppUrl' 'https://<public-frontend-origin>'
```

Gmail uses port 587 with STARTTLS and requires authentication. Use a Google App Password where available (two-step verification is required), not the account password; Google Workspace policies may restrict this. The SMTP server must support STARTTLS. `PublicAppUrl` must be an HTTPS frontend URL accessible to candidates, with `/api` routed to the backend; localhost is not accessible to external candidates. The application does not monitor replies sent directly to the mailbox: it records acceptance or refusal through the confirmation link. A transport failure can leave delivery uncertain; check the mailbox before retrying. An interrupted request may leave the status `sending`, requiring administrative investigation. No email is sent merely by moving a card.

Run `sqlcmd -S '.\SQLEXPRESS' -d HRM_2026 -E -b -f 65001 -i ../Script/verify-candidate-negotiation.sql` for the rollback-only database check. The API verification script simulates an invitation and does not send email; configure a dedicated test SMTP server and test recipient to verify real delivery.

## Candidate APIs

Swagger lists the candidate endpoints under **Candidates**. `GET /api/candidates` searches name, code or email and returns one-based pages; `GET /api/candidates/{code}` loads the profile and its related sections. `POST /api/candidates` creates its basic fields, and `DELETE /api/candidates/{id}` deletes the profile and its sections; deletion returns 409 if recruitment history refers to that candidate. Reads require `Candidates.Read.All`, creation requires `Candidates.Create`, and update/delete require `Candidates.Write.All`; writes also require a CSRF token. Admin bypasses these action checks. Examples and descriptions are shown in Swagger. To verify against the local database, run `pwsh -File scripts/verify-candidate-api.ps1 -Password '<development password>'`. The script creates and deletes only its own uniquely named test profile.

## Role permissions

The Admin-only `GET /api/role-permissions` lists roles and supported action grants. `PUT /api/role-permissions/{roleId}` accepts `permissionId` and `granted` and requires a CSRF token. Admin grants cannot be modified through the endpoint. Candidate, recruitment batch and recruitment tracking actions are enforced using current grants on each authenticated request; permissions for assigned records, assignment management and other future actions are not yet enforced or exposed by the page. Recruitment batch listing requires `RecruitmentBatches.Read.All`; creation requires `RecruitmentBatches.Create`. Tracking permissions are described above. Changes take effect in existing sessions on the next request. Verify with `pwsh -File scripts/verify-permissions-api.ps1 -AdminPassword '<development password>'` against a development server on port 7207; it creates and removes its own test user and role.

`PUT /api/candidates/{code}` replaces the basic fields (`fullName`, `email`, `phone`, `position`, `applicationDate`, and `educationLevel`); the candidate code and related sections are unchanged. It returns 204 on success or 404 when the code does not exist. Apply `../Script/script.sql` before using this endpoint.

## Adding an API

1. Identify the feature and inspect its existing code and the SQL objects in `../Script/script.sql`. Place the API under `Features/<Feature>/`, following the existing feature structure. Use the feature's controller and models, adding them when needed.
2. Define the request and response models and the endpoint contract. Keep the controller responsible for HTTP handling; put each function's business logic in its own service file under the feature's `Services/` directory.
3. Reuse existing stored procedures, functions, and views where appropriate. Add or update these SQL objects in `../Script/script.sql` using `CREATE OR ALTER` and the batch separation required by SQL Server. A stored procedure should compose the relevant functions and views; the service calls the stored procedure rather than calling those objects directly. Keep table schema changes in versioned SQL migrations as described in Setup.
4. Inject `IStoredProcedureExecutor` into the service. Declare parameters with explicit SQL types, call the stored procedure, and map results in private service methods. Account for the executor's first-result-set and transaction limitations described above.
5. Register the service in the feature's service collection extension, and ensure the feature registration is included in `Infrastructure/`. Connect the controller action to the service and use the response conventions below.
6. Apply the SQL script to the development database, then verify the endpoint and relevant database behavior. Run the build and format checks described below; database-backed verification requires a reachable SQL Server.

## API conventions and shared helpers

Return `ApiResponse<T>.Ok(data)` for successful responses with a body. Use `ApiResponse<T>.Fail(message, errors, traceId)` for errors that already have a response body. JSON uses camel case:

```json
{ "success": true, "data": { "id": 1 }, "pagination": { "page": 1, "pageSize": 1, "totalItems": 1, "totalPages": 1 }, "message": null, "errors": null, "traceId": null }
```

```json
{ "success": false, "data": null, "pagination": { "page": 1, "pageSize": 1, "totalItems": 0, "totalPages": 0 }, "message": "Validation failed.", "errors": { "field": ["Invalid value."] }, "traceId": "request-id" }
```

This changes the existing CSRF and `me` response bodies: clients must read their payload from `data`. HTTP 204 responses remain bodyless; registration currently returns a bodyless HTTP 201 on success. Error responses include a request trace ID. Automatic request-model validation, CSRF failures, and otherwise empty 4xx/5xx status responses use the same envelope. `GlobalExceptionHandler` logs unhandled exceptions and returns a generic HTTP 500 without exposing exception details. Responses that have already started cannot be replaced by the handler.

Every response envelope includes `pagination`. `Ok` treats a non-null result as a single item; null results and errors use an empty count. For a list, use `OkPage` so `data` is the list and `pagination` describes the full result:

```csharp
return Ok(ApiResponse<EmployeeDto>.OkPage(items, pageNumber, pageSize, totalItems));
```

Pages are one-based. `items` contains the requested page, while `totalItems` is the count before pagination; `totalPages` is calculated from that count and page size. Both page and page size must be positive, and total items must be nonnegative. The wrapper does not query or paginate data; the service or stored procedure must do that and validate any application-specific page-size limits.

Keep feature logic and private reader mapper methods in their respective services. Declare SQL parameter arrays before calling `IStoredProcedureExecutor`; use explicit SQL types and retain output parameter instances when their values are needed after execution. Keep shared infrastructure in `Common/` and registration or pipeline setup in `Infrastructure/`.

For local verification, run `dotnet build BackEnd.sln --no-restore` and `dotnet format BackEnd.sln --no-restore --verify-no-changes`. The format check applies to the whole solution; omit `--no-restore` when dependencies have not yet been restored. Database-backed flows require an installed schema and a reachable SQL Server.
