# wrmetabolic

App Flutter para calculo de TMB com persistencia via API.

## Backend API (PHP + MySQL relacional)

Crie o banco no MySQL:

`CREATE DATABASE wrmetabolic CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`

Defina as variaveis de ambiente (PowerShell):

`$env:DB_HOST="127.0.0.1"`
`$env:DB_PORT="3306"`
`$env:DB_NAME="wrmetabolic"`
`$env:DB_USER="root"`
`$env:DB_PASS=""`

Para recuperacao de senha por Gmail SMTP:

`$env:SMTP_HOST="smtp.gmail.com"`
`$env:SMTP_PORT="465"`
`$env:SMTP_USER="seuemail@gmail.com"`
`$env:SMTP_PASS="senha_de_app_do_gmail"`
`$env:SMTP_FROM="seuemail@gmail.com"`
`$env:SMTP_FROM_NAME="WR Metabolic"`

1. Entre na pasta `api`:
   - `cd api`
2. Suba o servidor embutido do PHP:
   - `php -S 0.0.0.0:3333 index.php`

O script `api/migrate.php` cria e ajusta as tabelas relacionais:

- `usuarios`
- `auth_tokens`
- `historico`

API local: `http://localhost:3333`

## Flutter apontando para a API

No Android Emulator, use:

`flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3333`

No dispositivo fisico, troque para o IP da sua maquina na rede local, por exemplo:

`flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3333`

Para ambiente de producao, use a URL publica da API:

`flutter run --dart-define=API_BASE_URL=https://seu-dominio.com/api`
