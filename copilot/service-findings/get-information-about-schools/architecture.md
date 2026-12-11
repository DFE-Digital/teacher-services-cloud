# get-information-about-schools (GIAS): architecture

Source: audit of commit e67f2d0, reported not re-checked against deployed environments.

## What it is
DfE web UI for searching and managing establishment (school), group/trust and governor data. Principals: anonymous public searchers; authenticated establishment/trust/LA staff; back-office operators; admins who manage news and notifications. Most data and business rules live in a backend "Texuna" API outside this repo. This repo is the web tier (`Web/Edubase.Web.UI`) plus service clients (`Web/Edubase.Services*`, `Web/Edubase.Data`).

## Stack and deployment
- C# ASP.NET MVC 5 and Web API on .NET Framework 4.8, Razor, Vue, webpack/npm. Solution: `Web/EdubaseWeb.sln`.
- Azure DevOps pipelines (`azure-pipelines.yml`, `pipelines/`) build, test and package `Edubase.Web.UI.zip`, then deploy to Azure App Service (Windows). Not on AKS.
- `containerisation/Dockerfile` (Windows Server Core, ASP.NET 4.8.1) is an in-progress alternative. It expects a pre-published site and a `/health/live` endpoint that is not implemented yet.
- Build and test need Windows, MSBuild and VSTest.

## Main surfaces
- MVC controllers and areas (`Controllers/`, `Areas/Establishments|Groups|Governors`); Web API controllers (`Controllers/Api/*`, `Areas/Groups/Controllers/GroupApiController.cs`).
- Search with search-state tokens (`?tok=`) stored in Azure Table storage; URL-token wizard state in edit flows.
- Bulk uploads, search/extract downloads, approvals, change history.
- Outbound HTTP: Texuna API (`HttpClientWrapper`), OS Places, Azure Maps, Companies House.

## Sign-in and config
- External SAML sign-in (Sustainsys.Saml2) with OWIN cookie auth; roles loaded in `AccountController`; role groups in `Helpers/AuthorizedRoles.cs`.
- Startup class is picked by the `owin:appStartup` app setting (`StartupSecureAccess` or `StartupSASimulator`). Effective value per environment is set outside the repo.
- Pipeline secrets come from Key Vault.

## Not visible from source
Deployed headers/CSP, WAF/Front Door, App Service settings, Key Vault values, SAML IdP metadata, and backend API authorisation behaviour.
