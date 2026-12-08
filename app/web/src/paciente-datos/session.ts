// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// The sign-in e-mail kept in sessionStorage by the access pages: the profile route does not return it (D-64). xd
const KEY = 'portal.sesion';

function stored(): object {
  try {
    const raw: unknown = JSON.parse(sessionStorage.getItem(KEY) ?? 'null');
    return typeof raw === 'object' && raw !== null ? raw : {};
  } catch {
    return {};
  }
}

export function rememberedEmail(): string {
  const email: unknown = Reflect.get(stored(), 'email');
  return typeof email === 'string' ? email : '';
}

// After a change the new e-mail is the one shown and the one the sign-in uses. xd
export function rememberEmail(email: string): void {
  sessionStorage.setItem(KEY, JSON.stringify({ ...stored(), email }));
}
