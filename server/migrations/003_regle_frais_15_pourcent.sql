-- KËRLINK — règle des frais de mise en relation (décision du 2026-12-14) :
-- 15 % du salaire mensuel convenu, payés uniquement par le client.

-- Salaire réellement convenu entre le client et l'aide (peut différer du budget initial du client).
-- Les frais sont calculés sur ce montant par l'API lors de la confirmation.
ALTER TABLE requests
  ADD COLUMN agreed_salary_fcfa integer CHECK (agreed_salary_fcfa > 0);

-- Réglage modifiable par l'admin ; valeur initiale = décision de la direction.
INSERT INTO app_settings (key, value)
VALUES ('matching_fee', '{"mode": "percent_of_agreed_salary", "rate": 0.15, "payer": "client"}')
ON CONFLICT (key) DO NOTHING;
