This is an Expo/React Native mobile application. Prioritize mobile-first patterns, performance, and cross-platform compatibility.

## Expo has changed — do not trust your training data

Expo ships breaking changes every SDK release. APIs you remember are likely renamed, moved, or removed. Before writing any code that touches an Expo, EAS, or React Native API:

1. Read the major version of the `expo` package in `package.json`.
2. Fetch the matching versioned docs: `https://docs.expo.dev/versions/v<major>.0.0/`
3. For anything else, fetch https://docs.expo.dev/llms.txt — an index of all Expo docs with corrections to common LLM misconceptions. Follow its links to the specific page you need; never answer from memory.

## Commands

Use `bunx` instead of `npx` if the project uses bun (`bun.lock` present).

```bash
npx expo install <package>  # ALWAYS use instead of npm/yarn/pnpm/bun add — resolves SDK-compatible versions
npx expo start              # start the dev server
npx expo lint               # lint
npx tsc --noEmit            # typecheck
npx expo-doctor             # diagnose dependency and config issues
npx expo install --fix      # fix incompatible package versions
```

Run lint and typecheck before declaring any task done.

## Navigation & Routing

- Use **Expo Router** for all navigation. Routes live in `src/app/` — every file there is a screen, `_layout.tsx` files define navigators. Keep non-route code (components, hooks, utils) outside `src/app/`.
- Import `Link`, `router`, and `useLocalSearchParams` from `expo-router`.
- Docs: https://docs.expo.dev/router/introduction.md

## Building with EAS

Use EAS to build, sign, and submit the app in the cloud (`eas build`, `eas submit`) and to ship over-the-air updates (`eas update`) — no local Xcode or Android Studio required. Run EAS CLI as `bunx eas-cli <command>` in Bun projects, or `npx eas-cli@latest <command>` otherwise; substitute that for bare `eas` in docs examples.
Docs: https://docs.expo.dev/eas/index.md

## Rules

- If `ios/` and `android/` directories do not exist, they are generated (Continuous Native Generation). Never create or edit them by hand — configure native behavior in `app.json` and config plugins.
- Expo Go only includes its bundled native modules. After adding a library with native code, the app needs a development build: `npx expo run:ios|android` locally, or `eas build --profile development`.
- Prefer recommended Expo modules over third-party libraries, and check your available skills before adding dependencies. Docs: https://docs.expo.dev/versions/latest/index.md

---

# Projet KËRLINK — règles de développement (référentiel MCE)

**Référentiel obligatoire :** lis et applique [docs/REFERENTIEL_MCE.md](docs/REFERENTIEL_MCE.md) (prompt directeur MCE v1.0) avant toute intervention, en commençant par l'article 0.

## Contexte
- Application de mise en relation entre **clients** et **aides à domicile** (nettoyage, cuisine, gardiennage, nounou).
- L'**administrateur** est le seul lien entre client et aide à domicile.
- **Règle de confidentialité centrale :** un client ne doit jamais pouvoir obtenir le téléphone, le nom complet, l'adresse ou les documents d'une aide à domicile (et inversement). Cette règle s'applique côté serveur (API + vue SQL `public_workers`), jamais seulement en masquant l'interface (art. 10).
- Statut, architecture et décisions : [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Structure
- `src/app/` : routes Expo Router uniquement (groupes prévus : `(auth)`, `(client)`, `(worker)`, `(admin)`).
- `src/components/`, `src/hooks/`, `src/constants/`, `src/types/` : code partagé.
- `src/lib/` : clients techniques (ex. client back-end). `src/services/` : accès aux données par domaine.
- `server/` : API Node.js (Express 5, TypeScript) + PostgreSQL. Seul composant autorisé à accéder à la base.
- `server/migrations/` : migrations SQL versionnées, appliquées par `npm run migrate` (jamais de modification d'une migration déjà appliquée, jamais de recréation de la base de production).
- `docs/` : documentation projet.

## Interdits spécifiques
- Aucun secret (DATABASE_URL, JWT_SECRET…) dans l'application : uniquement dans `server/.env`. L'app ne contient que des variables `EXPO_PUBLIC_*` publiques.
- Les écrans client ne lisent les aides à domicile que via la vue `public_workers` ; téléphone, nom de famille, pièce d'identité et notes admin ne sortent que par les routes admin.
- Aucun moyen dans l'app de s'attribuer le rôle admin.
- Mettre à jour `docs/PROJECT_STATUS.md` après chaque intervention significative.
