# État du projet KËRLINK

## 2026-12-14 — Règle des frais, README, dépôt Git
**Décisions (utilisateur) :** frais de mise en relation = **15 % du salaire mensuel convenu**, payés **uniquement par le client** ; dépôt Git au nom de KËRLINK.

**Fait**
- Migration `003_regle_frais_15_pourcent.sql` : colonne `requests.agreed_salary_fcfa` (base de calcul), réglage `app_settings.matching_fee` = 15 %, payeur client.
- README réécrit pour KËRLINK. `LICENSE` retiré : c'était la licence MIT d'Expo, issue du modèle, qui aurait placé le code KËRLINK sous licence libre.
- Premier commit du dépôt local (branche `main`).

**Vérifié :** 003 appliquée seule sur une base existante (001+002) et 001→003 sur une base vierge, réglage présent (R). Publication sur GitHub : R, sur https://github.com/mariegueye046/KERLINK (branche main, commit c821288). À corriger : dépôt **public** et sur un compte personnel, alors que le projet traite des données personnelles (passer en privé ; transférer vers une organisation KËRLINK, art. 16).

## 2026-12-14 — Nom KËRLINK, profil détaillé, frais de mise en relation
**Décisions (utilisateur) :** l'application et l'entreprise s'appellent **KËRLINK** (MCE n'est que le référentiel de développement) ; KËRLINK facture des frais de mise en relation ; le client voit la photo, la religion et un profil détaillé de l'aide.

**Fait**
- Renommage : nom affiché `KËRLINK`, slug/scheme/paquets `kerlink`, base locale `kerlink_dev`.
- Migration `002_profil_detaille_et_frais.sql` : genre, date de naissance (18 ans minimum), nationalité, langues, religion avec consentement obligatoire, situation familiale, enfants, études, logée ou non, compétences, jours disponibles, anciens employeurs (admin uniquement) ; frais sur les demandes (montant, statut, Wave / Orange Money / espèces, référence, date) ; table `app_settings` ; vue `public_workers` enrichie (âge calculé, jamais la date de naissance).

**Vérifié** (base temporaire isolée, arrêtée après les tests)
| Test | Résultat |
|---|---|
| `migrate` n'applique que la 002 sur une base déjà en 001 | R |
| Vue : âge calculé ; religion affichée seulement si consentement | R |
| Vue : 0 colonne interdite (phone, last_name, email, id_document_id, admin_notes, password_hash, birth_date, previous_employers, consentement) | R |
| Refus : religion sans consentement, aide de moins de 18 ans, frais « payés » sans montant, moyen ni date | R |
| Frais « payés » complets acceptés | R |

**Décisions en attente**
- Avant production : déclaration du traitement à la CDP (données sensibles), politique de confidentialité, CGU.

## 2026-12-14 — Back-end Node + PostgreSQL (socle)
**Décisions (utilisateur) :** PostgreSQL sans service managé ; client qui parcourt des profils filtrés puis choisit un profil ; l'admin transmet via WhatsApp ; Sénégal, FCFA ; paiement laissé à la proposition technique.

**Fait**
- Suppression de `supabase/`, création de `server/` : Express 5, TypeScript, zod, helmet, cors, pg, bcryptjs, jsonwebtoken.
- Migration `001_schema_initial.sql` : users, media, worker_profiles, worker_services, requests, request_events, vue `public_workers`.
- Lanceur de migrations idempotent (`npm run migrate`, transaction par fichier, table `schema_migrations`).
- Configuration validée au démarrage (refus si une variable manque). Route `/health`. Erreurs génériques renvoyées au client.
- `server/` exclu du typecheck et du lint de l'app ; `.env.example` (app et serveur) mis à jour.
- Documentation : ARCHITECTURE (parcours, WhatsApp, paiement), AGENTS.

**Vérifié** (base PostgreSQL 18 temporaire et isolée, port 55432, supprimée après les tests)
| Test | Résultat |
|---|---|
| Application de la migration | R |
| Vue `public_workers` : n'affiche que les aides validées | R |
| Vue `public_workers` : aucune colonne sensible (phone, last_name, email, id_document_id, admin_notes, password_hash) | R |
| Refus d'un téléphone hors format E.164, d'un téléphone en double, d'une expérience négative | R |
| `migrate` lancé deux fois : la seconde exécution n'applique rien | R |
| Démarrage refusé si DATABASE_URL est absente | R |
| `/health` → 200, route inconnue → 404 JSON, en-têtes helmet présents | R |
| `typecheck` serveur, `typecheck` et `lint` app | R |
| Base de développement sur le PostgreSQL local de l'utilisateur | NE : identifiants non fournis |

**Prochaine étape :** routes d'authentification (inscription client et aide, connexion, JWT), avec tests d'accès interdits.

**Décisions en attente**
- (Résolues le 2026-12-14, voir l'entrée ci-dessus.)

**À traiter :** `npm audit` côté app signale 8 vulnérabilités (dont 1 critique) dans les dépendances du modèle Expo. À analyser avant la production, sans `--force`.

## 2026-12-14 — Restructuration initiale
- Sauvegarde de l'état initial : `Downloads/KeerLink_sauvegarde_2026-12-14.tar.gz` (hors node_modules).
- Supprimés : `KERLINK/` (doublon du modèle), `example/` (démo), `App.tsx` (import cassé, inutilisé), `.expo/` (généré).
- Créé : `src/app/_layout.tsx`, écran d'accueil temporaire, arborescence `src/`, `docs/`.
- App renommée KeerLink (slug/scheme `keerlink`), script `typecheck`, `tsconfig` JSX `react-jsx`, ESLint configuré, `.env` ignoré.
- Vérifié : typecheck, lint et bundle Android (`expo export`) OK.
