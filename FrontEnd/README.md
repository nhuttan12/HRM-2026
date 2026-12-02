# HRMFrontEnd2026

This project was generated using [Angular CLI](https://github.com/angular/angular-cli) version 22.1.2.

## Development server

To start a local development server, run:

```bash
npm start
```

Once the server is running, open your browser and navigate to `http://localhost:4200/`. The application will automatically reload whenever you modify any of the source files.

Use `npm start` on Windows to run the development server with the `/api` proxy.
The script exports the public .NET development certificate into the ignored
`.angular` directory so Node can verify the local backend's HTTPS certificate.
The backend must be running at `https://localhost:7206`; browser requests use
the frontend origin so Secure, SameSite cookies and CSRF work locally. Ensure
the .NET HTTPS development certificate exists and is trusted on your machine.

## Generate the backend API client

Start the backend in Development mode with HTTPS, then run `npm run api:generate`.
The generator reads `https://localhost:7206/openapi/v1.json` and writes generated
models and services to `src/app/apis/`; do not edit generated files directly.
For a different listening address, run for example:

```powershell
npm run api:generate -- -OpenApiUrl https://localhost:7206/openapi/v1.json
```

The HTTPS development certificate must be trusted. Generated requests use the
server URL from the OpenAPI document. The frontend sends cookies to that API;
for state-changing calls, fetch a CSRF token before login, then fetch a new token
after login and pass it as `X-CSRF-TOKEN`. Regenerate the client when the backend
contract changes. Generation replaces stale files inside `src/app/apis/`.

The `/login` page uses the generated authentication client. A route guard checks
the current session through `GET /api/auth/me`, and the backend validates the
HttpOnly cookie on protected requests. If a protected API returns HTTP 401, the
frontend opens `/login` and restores the previous local URL after login. HTTP 403,
invalid login credentials and network failures are handled separately; no token
is read or stored in browser JavaScript. The backend has no refresh-token flow.

## Code scaffolding

Angular CLI includes powerful code scaffolding tools. To generate a new component, run:

```bash
ng generate component component-name
```

For a complete list of available schematics (such as `components`, `directives`, or `pipes`), run:

```bash
ng generate --help
```

## Building

To build the project run:

```bash
ng build
```

This will compile your project and store the build artifacts in the `dist/` directory. By default, the production build optimizes your application for performance and speed.

## Running unit tests

To execute unit tests with the [Vitest](https://vitest.dev/) test runner, use the following command:

```bash
ng test
```

## Running end-to-end tests

For end-to-end (e2e) testing, run:

```bash
ng e2e
```

Angular CLI does not come with an end-to-end testing framework by default. You can choose one that suits your needs.

## Additional Resources

For more information on using the Angular CLI, including detailed command references, visit the [Angular CLI Overview and Command Reference](https://angular.dev/tools/cli) page.
