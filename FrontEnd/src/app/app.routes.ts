import { Routes } from '@angular/router';
import { MainLayout } from './layouts/main-layout';
import { authGuard } from './core/auth/auth.guard';

export const routes: Routes = [
  {
    path: 'offer-response',
    loadComponent: () => import('./components/auth/offer-response/offer-response.component').then((m) => m.OfferResponseComponent),
  },
  {
    path: 'login',
    loadComponent: () =>
      import('./components/auth/login/login-page.component').then((m) => m.LoginPageComponent),
  },
  {
    path: 'register',
    loadComponent: () =>
      import('./components/auth/register/register-page.component').then(
        (m) => m.RegisterPageComponent,
      ),
  },
  {
    path: '',
    component: MainLayout,
    canActivate: [authGuard],
    runGuardsAndResolvers: 'always',
    children: [
      {
        path: '',
        redirectTo: 'candidate-profile',
        pathMatch: 'full',
      },
      {
        path: 'candidate-profile',
        loadComponent: () =>
          import('./components/candidate-profile/candidate-profile-page.component').then(
            (m) => m.CandidateProfilePageComponent,
          ),
      },
      {
        path: 'recruitment-tracking',
        loadComponent: () =>
          import('./components/recruitment-tracking/recruitment-tracking.component').then(
            (m) => m.RecruitmentTrackingComponent,
          ),
      },
      {
        path: 'recruitment-batch',
        loadComponent: () =>
          import('./components/recruitment-batch/recruitment-batch-page.component').then(
            (m) => m.RecruitmentBatchPageComponent,
          ),
      },
      {
        path: 'role-permissions',
        loadComponent: () =>
          import('./components/role-permissions/role-permissions-page.component').then(
            (m) => m.RolePermissionsPageComponent,
          ),
      },
    ],
  },
];
