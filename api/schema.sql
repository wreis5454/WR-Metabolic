USE u182528050_devmob263;

CREATE TABLE IF NOT EXISTS usuarios (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(190) NOT NULL,
  email VARCHAR(190) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS auth_tokens (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  purpose ENUM('reset', 'change') NOT NULL,
  token_hash VARCHAR(64) NOT NULL,
  pending_password_hash VARCHAR(255) NULL,
  expires_at BIGINT NOT NULL,
  consumed_at BIGINT NULL,
  created_at BIGINT NOT NULL,
  CONSTRAINT fk_auth_tokens_user
    FOREIGN KEY (user_id) REFERENCES usuarios (id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS historico (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NULL,
  user_uid VARCHAR(190) NULL,
  user_email VARCHAR(190) NULL,
  peso DOUBLE NOT NULL,
  altura DOUBLE NOT NULL,
  idade INT NOT NULL,
  genero VARCHAR(32) NOT NULL,
  resultado DOUBLE NOT NULL,
  fator_atividade DOUBLE NULL,
  tmb DOUBLE NULL,
  tdee DOUBLE NULL,
  deficit_diario DOUBLE NULL,
  meta_calorica_diaria DOUBLE NULL,
  meta_perda_semanal_kg DOUBLE NULL,
  agua_ml_dia DOUBLE NULL,
  exercicio_minutos_semanais INT NULL,
  treino_forca_dias INT NULL,
  proteina_gramas_dia DOUBLE NULL,
  gordura_gramas_dia DOUBLE NULL,
  carboidratos_gramas_dia DOUBLE NULL,
  alerta TEXT NULL,
  orientacoes TEXT NULL,
  plano_json LONGTEXT NULL,
  criado_em BIGINT NOT NULL,
  atualizado_em BIGINT NULL,
  CONSTRAINT fk_historico_user
    FOREIGN KEY (user_id) REFERENCES usuarios (id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_historico_user_id ON historico (user_id);
CREATE INDEX idx_historico_user_email ON historico (user_email);
CREATE INDEX idx_historico_user_uid ON historico (user_uid);
CREATE INDEX idx_historico_atualizado_em ON historico (atualizado_em);
CREATE INDEX idx_auth_tokens_user_id ON auth_tokens (user_id);
CREATE INDEX idx_auth_tokens_purpose ON auth_tokens (purpose);
CREATE UNIQUE INDEX idx_auth_tokens_token_hash ON auth_tokens (token_hash);
