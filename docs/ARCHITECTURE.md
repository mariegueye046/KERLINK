# Architecture KËRLINK

Décisions validées le 2026-12-14 : back-end **Node.js + PostgreSQL** (pas de service managé), Sénégal, montants en **FCFA**, communication via **WhatsApp**.

## Vue d'ensemble

```
App Expo (Android / iOS / web) — Expo Router
  ├─ (auth)    connexion / inscription (client ou aide à domicile)
  ├─ (client)  catalogue filtré, fiche profil, « Je choisis ce profil », suivi
  ├─ (worker)  profil, photo, pièce d'identité, statut du dossier
  └─ (admin)   inscrits, validation, demandes, boutons WhatsApp
        │  HTTPS + jeton JWT
        ▼
API server/ (Express 5, TypeScript, zod, bcrypt)
  └─ seul composant qui parle à la base ; contrôle rôle + ressource à chaque route
        │
        ▼
PostgreSQL
  ├─ données métier (users, worker_profiles, requests…)
  ├─ médias en bytea (photos, pièces d'identité) : persistants, sauvegardés avec la base
  └─ vue public_workers : seule source des écrans client
```

## Parcours métier

1. **Aide à domicile** : s'inscrit (identité, téléphone, services, expérience, disponibilité et jours, salaire souhaité, quartier, photo, pièce d'identité, genre, date de naissance, nationalité, langues, religion facultative, situation familiale, nombre d'enfants, niveau d'études, logée ou non, compétences, anciens employeurs) → dossier `pending` → n'apparaît pas aux clients.
2. **Admin** : vérifie le dossier (voit tout, y compris téléphone et pièce) → `validated` ou `suspended`.
3. **Client** : s'inscrit → parcourt les profils validés, filtrés par service, quartier, expérience, disponibilité, salaire → ouvre une fiche détaillée (prénom + initiale, photo, âge, genre, nationalité, langues, religion si consentie, situation familiale, niveau d'études, logée ou non, compétences, jours disponibles, services, expérience, description, quartier, salaire souhaité) → **« Je choisis ce profil »** en précisant budget, fréquence, date de début, message → demande `new`.
4. **Admin** : voit la demande avec les coordonnées des deux parties → bouton **WhatsApp** vers l'aide (message prérempli) → `worker_contacted` → `confirmed` ou `declined` → informe le client (WhatsApp ou statut dans l'app) → `concluded`.
5. Chaque changement de statut est historisé dans `request_events`.

Le client ne voit jamais le téléphone de l'aide, ni l'inverse : seul l'admin les voit.

## WhatsApp

- **v1, gratuit et immédiat :** boutons qui ouvrent WhatsApp avec un message prérempli (lien `https://wa.me/<numéro>?text=...`). L'admin envoie depuis son propre WhatsApp ou WhatsApp Business. Ces boutons sont présents uniquement dans les écrans admin. Côté client, un bouton « Contacter KËRLINK » ouvre le WhatsApp de l'admin, dont le numéro public est défini dans `EXPO_PUBLIC_ADMIN_WHATSAPP`.
- **Plus tard, en option :** API WhatsApp Business (Meta) pour des notifications automatiques. Elle exige une vérification Meta Business et des modèles de messages approuvés, et elle est payante par conversation. **Validation de la direction requise.**

## Paiement (proposition)

- **v1 (validée) :** aucun paiement dans l'application. Le salaire est réglé directement entre le client et l'aide. KËRLINK facture des **frais de mise en relation : 15 % du salaire mensuel convenu (`agreed_salary_fcfa`), payés uniquement par le client**. Le taux est réglable dans `app_settings.matching_fee` (migration 003). Le client les règle par **Wave, Orange Money ou en espèces**. L'admin enregistre ensuite sur la demande le montant, le moyen de paiement, la référence de transaction et la date (migration 002).
- **v2, en option :** paiement intégré via un agrégateur sénégalais (PayDunya, PayTech, ou l'API Wave Business). Il faut un compte marchand, il y a des commissions, et c'est une **décision de la direction**.

## Rôles et accès (contrôlés par l'API)

| Rôle | Accès |
|---|---|
| client | son profil, ses demandes, vue `public_workers` et photos des profils validés |
| worker | son profil, son statut de dossier ; aucune donnée client |
| admin | tout ; rôle attribué uniquement en base, jamais via l'API publique |

## Modèle de données

Voir [server/migrations/001_schema_initial.sql](../server/migrations/001_schema_initial.sql).

- **users** : rôle, téléphone unique au format E.164 (+221…), e-mail facultatif, hash du mot de passe, nom, prénom, ville, quartier, actif
- **media** : photos et pièces d'identité (jpeg/png/webp/pdf, 5 Mo maximum)
- **worker_profiles** : expérience, disponibilité, salaire souhaité en FCFA, description, photo, pièce, statut, notes admin ; depuis la migration 002 : genre, date de naissance (18 ans minimum), nationalité, langues, religion et consentement associé, situation familiale, enfants, niveau d'études, logée ou non, compétences, jours disponibles, anciens employeurs (admin uniquement)
- **worker_services** : nettoyage, cuisine, gardiennage, nounou (plusieurs possibles)
- **requests** : client, aide choisie, service, budget en FCFA, fréquence, date, message, statut, notes admin
- **request_events** : historique des statuts
- **requests (frais, migration 002)** : montant des frais, statut (non payé / payé / offert), moyen de paiement (Wave / Orange Money / espèces), référence, date, admin qui a enregistré
- **app_settings** : paramètres admin (ex. montant par défaut des frais)
- **public_workers** (vue) : profils validés **sans** téléphone, nom de famille, e-mail, pièce d'identité, date de naissance exacte (seul l'âge est affiché), anciens employeurs ni notes admin

## Données sensibles (religion)
La religion est une donnée sensible au sens de la loi sénégalaise n° 2008-12. Elle est **facultative**. La base refuse de l'enregistrer sans consentement explicite et horodaté de l'aide (`sensitive_data_consent_at`), et la vue client ne l'affiche qu'avec ce consentement. Elle est affichée sur la fiche, mais **ne sert pas de filtre de recherche** (risque de discrimination). Avant la mise en production, il faut une déclaration du traitement auprès de la CDP (Commission de Protection des Données Personnelles) et une politique de confidentialité.

## Environnements

| | Base | Configuration |
|---|---|---|
| Local | `kerlink_dev` (PostgreSQL local) | `server/.env`, `.env` |
| Préproduction / production | à définir (hébergeur Node + PostgreSQL) | secrets distincts par environnement |

**Sauvegarde :** un `pg_dump` couvre à la fois les données et les médias, puisque ceux-ci sont en base. La fréquence et le test de restauration restent à définir avant la mise en production (art. 19).
