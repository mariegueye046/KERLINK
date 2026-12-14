-- KËRLINK — profil détaillé des aides à domicile + frais de mise en relation

CREATE TYPE gender AS ENUM ('femme', 'homme');
CREATE TYPE housing_preference AS ENUM ('logee', 'non_logee', 'indifferent');
CREATE TYPE education_level AS ENUM ('aucun', 'primaire', 'college', 'lycee', 'superieur', 'formation_pro');
CREATE TYPE marital_status AS ENUM ('celibataire', 'mariee', 'divorcee', 'veuve');
CREATE TYPE fee_status AS ENUM ('unpaid', 'paid', 'waived');
CREATE TYPE payment_method AS ENUM ('wave', 'orange_money', 'especes', 'autre');

-- Détails du profil. Données sensibles (religion) : facultatives et affichées seulement avec
-- consentement explicite de l'aide (loi sénégalaise n° 2008-12 sur les données personnelles).
ALTER TABLE worker_profiles
  ADD COLUMN gender            gender,
  ADD COLUMN birth_date        date CHECK (birth_date <= current_date - interval '18 years'),
  ADD COLUMN nationality       text CHECK (length(nationality) <= 60),
  ADD COLUMN languages         text[] NOT NULL DEFAULT '{}',        -- ex. {wolof, français, pulaar}
  ADD COLUMN religion          text CHECK (religion IN ('musulmane', 'chretienne', 'autre')),
  ADD COLUMN sensitive_data_consent_at timestamptz,                 -- consentement à afficher la religion
  ADD COLUMN marital_status    marital_status,
  ADD COLUMN children_count    integer CHECK (children_count BETWEEN 0 AND 20),
  ADD COLUMN education_level   education_level,
  ADD COLUMN housing           housing_preference,                  -- logée chez l'employeur ou non
  ADD COLUMN skills            text[] NOT NULL DEFAULT '{}',        -- ex. {cuisine sénégalaise, repassage, enfants en bas âge}
  ADD COLUMN available_days    text[] NOT NULL DEFAULT '{}',        -- ex. {lundi, mardi, ...}
  ADD COLUMN previous_employers text CHECK (length(previous_employers) <= 2000), -- références : admin uniquement
  ADD CONSTRAINT religion_requires_consent CHECK (religion IS NULL OR sensitive_data_consent_at IS NOT NULL);

-- Frais de mise en relation KËRLINK, réglés hors application (Wave / Orange Money / espèces)
-- et enregistrés par l'admin.
ALTER TABLE requests
  ADD COLUMN fee_fcfa        integer CHECK (fee_fcfa >= 0),
  ADD COLUMN fee_status      fee_status NOT NULL DEFAULT 'unpaid',
  ADD COLUMN fee_method      payment_method,
  ADD COLUMN fee_reference   text CHECK (length(fee_reference) <= 100), -- n° de transaction Wave/OM
  ADD COLUMN fee_paid_at     timestamptz,
  ADD COLUMN fee_recorded_by uuid REFERENCES users(id),
  ADD CONSTRAINT fee_paid_consistency CHECK (fee_status <> 'paid' OR (fee_paid_at IS NOT NULL AND fee_method IS NOT NULL AND fee_fcfa IS NOT NULL));

-- Paramètres modifiables par l'admin (ex. montant par défaut des frais).
CREATE TABLE app_settings (
  key        text PRIMARY KEY,
  value      jsonb NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid REFERENCES users(id)
);

-- Vue client enrichie : colonnes ajoutées en fin de vue. Toujours sans téléphone, nom de famille,
-- e-mail, pièce d'identité, date de naissance exacte, références ni notes admin.
CREATE OR REPLACE VIEW public_workers AS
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
  ARRAY(SELECT ws.service FROM worker_services ws WHERE ws.worker_id = u.id ORDER BY ws.service) AS services,
  wp.gender,
  date_part('year', age(wp.birth_date))::integer AS age,
  wp.nationality,
  wp.languages,
  CASE WHEN wp.sensitive_data_consent_at IS NOT NULL THEN wp.religion END AS religion,
  wp.marital_status,
  wp.children_count,
  wp.education_level,
  wp.housing,
  wp.skills,
  wp.available_days
FROM users u
JOIN worker_profiles wp ON wp.user_id = u.id
WHERE u.role = 'worker' AND u.is_active AND wp.status = 'validated';
