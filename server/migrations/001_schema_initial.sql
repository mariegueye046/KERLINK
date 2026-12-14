-- KeerLink — schéma initial
-- Règle : ne jamais modifier une migration déjà appliquée ; en créer une nouvelle.

CREATE TYPE user_role AS ENUM ('client', 'worker', 'admin');
CREATE TYPE service_type AS ENUM ('nettoyage', 'cuisine', 'gardiennage', 'nounou');
CREATE TYPE worker_status AS ENUM ('pending', 'validated', 'suspended');
CREATE TYPE work_frequency AS ENUM ('ponctuel', 'temps_partiel', 'temps_plein');
CREATE TYPE media_kind AS ENUM ('photo', 'id_document');
CREATE TYPE request_status AS ENUM (
  'new',              -- le client a choisi un profil
  'in_progress',      -- l'admin traite la demande
  'worker_contacted', -- l'admin a contacté l'aide (WhatsApp)
  'confirmed',        -- l'aide accepte, mise en relation faite par l'admin
  'declined',         -- l'aide refuse ou indisponible
  'cancelled',        -- annulée par le client ou l'admin
  'concluded'         -- prestation conclue
);

CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Comptes (clients, aides à domicile, admins). Connexion par téléphone + mot de passe.
CREATE TABLE users (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  role          user_role NOT NULL,
  phone         text NOT NULL UNIQUE CHECK (phone ~ '^\+[1-9][0-9]{7,14}$'), -- format E.164, ex. +221771234567
  email         text,
  password_hash text NOT NULL,
  first_name    text NOT NULL CHECK (length(trim(first_name)) BETWEEN 1 AND 80),
  last_name     text NOT NULL CHECK (length(trim(last_name)) BETWEEN 1 AND 80),
  city          text NOT NULL DEFAULT 'Dakar',
  district      text,               -- quartier
  is_active     boolean NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX users_email_unique ON users (lower(email)) WHERE email IS NOT NULL;
CREATE TRIGGER users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Médias stockés en base : persistants, sauvegardés avec la base, indépendants des déploiements (art. 9).
CREATE TABLE media (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind        media_kind NOT NULL,
  mime_type   text NOT NULL CHECK (mime_type IN ('image/jpeg', 'image/png', 'image/webp', 'application/pdf')),
  size_bytes  integer NOT NULL CHECK (size_bytes > 0 AND size_bytes <= 5242880), -- 5 Mo max
  data        bytea NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX media_owner_idx ON media (owner_id);

-- Profil professionnel des aides à domicile.
CREATE TABLE worker_profiles (
  user_id             uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  bio                 text CHECK (length(bio) <= 1000),
  years_experience    integer NOT NULL CHECK (years_experience BETWEEN 0 AND 60),
  expected_salary_fcfa integer CHECK (expected_salary_fcfa >= 0), -- salaire mensuel souhaité
  availability        work_frequency NOT NULL,
  photo_id            uuid REFERENCES media(id) ON DELETE SET NULL,
  id_document_id      uuid REFERENCES media(id) ON DELETE SET NULL, -- jamais exposé hors admin
  status              worker_status NOT NULL DEFAULT 'pending',
  validated_at        timestamptz,
  validated_by        uuid REFERENCES users(id),
  admin_notes         text,                                         -- jamais exposé hors admin
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX worker_profiles_status_idx ON worker_profiles (status);
CREATE TRIGGER worker_profiles_updated_at BEFORE UPDATE ON worker_profiles FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE worker_services (
  worker_id uuid NOT NULL REFERENCES worker_profiles(user_id) ON DELETE CASCADE,
  service   service_type NOT NULL,
  PRIMARY KEY (worker_id, service)
);
CREATE INDEX worker_services_service_idx ON worker_services (service);

-- Demande d'un client pour un profil précis ; l'admin est le seul intermédiaire.
CREATE TABLE requests (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id     uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  worker_id     uuid NOT NULL REFERENCES worker_profiles(user_id) ON DELETE RESTRICT,
  service       service_type NOT NULL,
  budget_fcfa   integer NOT NULL CHECK (budget_fcfa > 0),
  frequency     work_frequency NOT NULL,
  start_date    date,
  district      text,
  message       text CHECK (length(message) <= 1000),
  status        request_status NOT NULL DEFAULT 'new',
  admin_notes   text,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX requests_status_idx ON requests (status, created_at DESC);
CREATE INDEX requests_client_idx ON requests (client_id);
CREATE INDEX requests_worker_idx ON requests (worker_id);
CREATE TRIGGER requests_updated_at BEFORE UPDATE ON requests FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Historique des changements de statut (traçabilité admin).
CREATE TABLE request_events (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  request_id  uuid NOT NULL REFERENCES requests(id) ON DELETE CASCADE,
  actor_id    uuid REFERENCES users(id) ON DELETE SET NULL,
  from_status request_status,
  to_status   request_status NOT NULL,
  note        text,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX request_events_request_idx ON request_events (request_id, created_at);

-- Seule source autorisée pour les écrans client : profils validés, SANS téléphone, nom de famille,
-- e-mail, pièce d'identité ni notes admin.
CREATE VIEW public_workers AS
SELECT
  u.id,
  u.first_name,
  left(u.last_name, 1) || '.' AS last_initial,
  u.city,
  u.district,
  wp.bio,
  wp.years_experience,
  wp.expected_salary_fcfa,
  wp.availability,
  wp.photo_id,
  ARRAY(SELECT ws.service FROM worker_services ws WHERE ws.worker_id = u.id ORDER BY ws.service) AS services
FROM users u
JOIN worker_profiles wp ON wp.user_id = u.id
WHERE u.role = 'worker' AND u.is_active AND wp.status = 'validated';
