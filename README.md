# KËRLINK

**Application de mise en relation entre clients et aides à domicile au Sénégal**: nettoyage, cuisine, gardiennage, nounou.

KËRLINK est le seul intermédiaire entre le client et l'aide à domicile. Le client ne voit jamais les coordonnées de l'aide : c'est l'administrateur KËRLINK qui organise la mise en relation, par WhatsApp.

> Statut : **en développement** (socle technique et base de données en place, écrans à venir).
> Voir [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md).

---

## Fonctionnement

| Étape | Qui | Quoi |
|---|---|---|
| 1 | Aide à domicile | S'inscrit avec un profil détaillé : services, expérience, langues, compétences, photo, pièce d'identité… |
| 2 | Administrateur | Vérifie et **valide** le dossier. Avant validation, le profil reste invisible. |
| 3 | Client | S'inscrit, **parcourt les profils** filtrés (service, quartier, expérience, disponibilité, salaire), consulte une fiche |
| 4 | Client | Choisit un profil : **« Je choisis ce profil »** (budget, fréquence, date, message) |
| 5 | Administrateur | Reçoit la demande, contacte l'aide sur **WhatsApp**, confirme la mise en relation |
| 6 | Client | Règle les **frais de mise en relation** : 15 % du salaire mensuel convenu, par Wave, Orange Money ou en espèces |

**Confidentialité :** le téléphone, le nom complet, la date de naissance, la pièce d'identité et les références d'une aide ne sont jamais envoyés à un client. Le serveur l'impose, pas seulement l'affichage. La religion est facultative et n'est affichée qu'avec le consentement explicite de l'aide.

## Technologies

| Partie | Technologie |
|---|---|
| Application mobile et web | Expo (React Native), Expo Router, TypeScript |
| API | Node.js, Express 5, TypeScript, zod |
| Base de données | PostgreSQL (photos et documents stockés en base) |
| Authentification | Téléphone + mot de passe (bcrypt), jeton JWT |
| Communication | Liens WhatsApp |

## Structure du dépôt

```
├─ src/app/            écrans de l'application (Expo Router)
├─ src/…               composants, hooks, services, types
├─ assets/             icônes et images fixes
├─ server/             API Node.js
│  ├─ src/             code de l'API
│  └─ migrations/      schéma PostgreSQL versionné
└─ docs/               architecture, état du projet, référentiel de développement
```

## Installation (développement)

Prérequis : Node.js 20 ou plus, PostgreSQL 16 ou plus.

### 1. Base de données et API
```bash
# créer une base locale vide, ex. : createdb kerlink_dev
cd server
npm install
cp .env.example .env   # renseigner DATABASE_URL et JWT_SECRET (jamais committé)
npm run migrate        # crée / met à jour le schéma, sans effacer de données
npm run dev            # API sur http://localhost:4000 (vérifier /health)
```

### 2. Application
```bash
npm install
cp .env.example .env   # EXPO_PUBLIC_API_URL, EXPO_PUBLIC_ADMIN_WHATSAPP
npx expo start
```

## Vérifications avant livraison
```bash
npx expo lint
npm run typecheck
cd server && npm run typecheck
```

## Documentation
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) : architecture, parcours, modèle de données, paiement, WhatsApp
- [docs/PROJECT_STATUS.md](docs/PROJECT_STATUS.md) : avancement, tests, décisions
- [AGENTS.md](AGENTS.md) : règles pour les développeurs et les assistants IA
- [docs/REFERENTIEL_MCE.md](docs/REFERENTIEL_MCE.md) : référentiel de développement appliqué au projet

## Sécurité
- Ne jamais committer de fichier `.env`, de mot de passe ni de clé.
- Le rôle administrateur s'attribue uniquement en base, jamais depuis l'application.
- Tester sur une base de développement, jamais sur la base de production.

---
© KËRLINK. Tous droits réservés.
