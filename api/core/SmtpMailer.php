<?php

declare(strict_types=1);

function smtpConfig(string $key, ?string $default = null): ?string
{
    $value = getenv($key);
    if ($value === false || trim($value) === '') {
        return $default;
    }

    return trim($value);
}

function smtpEncodeHeader(string $value): string
{
    return '=?UTF-8?B?' . base64_encode($value) . '?=';
}

function smtpReadResponse($socket): array
{
    $lines = [];
    $code = 0;

    while (!feof($socket)) {
        $line = fgets($socket, 515);
        if ($line === false) {
            break;
        }

        $lines[] = rtrim($line, "\r\n");
        if (preg_match('/^(\d{3})([\s-])/', $line, $matches) === 1) {
            $code = (int)$matches[1];
            if ($matches[2] === ' ') {
                break;
            }
        }
    }

    return ['code' => $code, 'lines' => $lines];
}

function smtpExpect($socket, int $expected, string $context): void
{
    $response = smtpReadResponse($socket);
    if ($response['code'] !== $expected) {
        throw new RuntimeException(
            sprintf(
                'SMTP %s failed: expected %d, got %d (%s)',
                $context,
                $expected,
                $response['code'],
                implode(' | ', $response['lines'])
            )
        );
    }
}

function smtpExpectAny($socket, array $expected, string $context): void
{
    $response = smtpReadResponse($socket);
    if (!in_array($response['code'], $expected, true)) {
        throw new RuntimeException(
            sprintf(
                'SMTP %s failed: expected %s, got %d (%s)',
                $context,
                implode('/', array_map('strval', $expected)),
                $response['code'],
                implode(' | ', $response['lines'])
            )
        );
    }
}

function smtpSendCommand($socket, string $command, int $expected, string $context): void
{
    fwrite($socket, $command . "\r\n");
    smtpExpect($socket, $expected, $context);
}

function smtpConnect(): array
{
    $host = smtpConfig('SMTP_HOST', 'smtp.gmail.com');
    $port = (int)smtpConfig('SMTP_PORT', '465');
    $timeout = (int)smtpConfig('SMTP_TIMEOUT', '15');

    $remote = $port === 465 ? "ssl://{$host}" : $host;
    $socket = fsockopen($remote, $port, $errno, $errstr, $timeout);
    if ($socket === false) {
        throw new RuntimeException('Nao foi possivel conectar no SMTP: ' . $errstr);
    }

    stream_set_timeout($socket, $timeout);
    smtpExpect($socket, 220, 'connect');

    return [$socket, $host, $port];
}

function smtpAuthenticate($socket, string $host): void
{
    smtpSendCommand($socket, 'EHLO ' . $host, 250, 'ehlo');

    if ((int)smtpConfig('SMTP_PORT', '465') === 587) {
        smtpSendCommand($socket, 'STARTTLS', 220, 'starttls');
        if (!stream_socket_enable_crypto($socket, true, STREAM_CRYPTO_METHOD_TLS_CLIENT)) {
            throw new RuntimeException('Nao foi possivel iniciar TLS no SMTP');
        }
        smtpSendCommand($socket, 'EHLO ' . $host, 250, 'ehlo-after-tls');
    }

    $username = smtpConfig('SMTP_USER');
    $password = smtpConfig('SMTP_PASS');
    if ($username === null || $password === null) {
        throw new RuntimeException('SMTP_USER e SMTP_PASS precisam ser configurados');
    }

    smtpSendCommand($socket, 'AUTH LOGIN', 334, 'auth-login');
    smtpSendCommand($socket, base64_encode($username), 334, 'auth-user');
    smtpSendCommand($socket, base64_encode($password), 235, 'auth-pass');
}

function smtpSendMail(string $toEmail, string $toName, string $subject, string $body): void
{
    $fromEmail = smtpConfig('SMTP_FROM', smtpConfig('SMTP_USER'));
    $fromName = smtpConfig('SMTP_FROM_NAME', 'WR Metabolic');

    if ($fromEmail === null) {
        throw new RuntimeException('SMTP_FROM ou SMTP_USER precisam ser configurados');
    }

    [$socket, $host, $port] = smtpConnect();

    try {
        smtpAuthenticate($socket, $host);
        smtpSendCommand($socket, 'MAIL FROM:<' . $fromEmail . '>', 250, 'mail-from');
        fwrite($socket, 'RCPT TO:<' . $toEmail . ">\r\n");
        smtpExpectAny($socket, [250, 251], 'rcpt-to');
        smtpSendCommand($socket, 'DATA', 354, 'data');

        $headers = [
            'From: ' . smtpEncodeHeader($fromName) . ' <' . $fromEmail . '>',
            'To: ' . ($toName !== '' ? smtpEncodeHeader($toName) . ' ' : '') . '<' . $toEmail . '>',
            'Subject: ' . smtpEncodeHeader($subject),
            'MIME-Version: 1.0',
            'Content-Type: text/plain; charset=UTF-8',
            'Content-Transfer-Encoding: 8bit',
        ];

        $message = implode("\r\n", $headers) . "\r\n\r\n" . $body;
        $message = preg_replace("/\r?\n/", "\r\n", (string)$message);
        $message = preg_replace('/^\./m', '..', $message);
        fwrite($socket, $message . "\r\n.\r\n");
        smtpExpect($socket, 250, 'message-body');

        fwrite($socket, "QUIT\r\n");
        smtpExpect($socket, 221, 'quit');
    } finally {
        fclose($socket);
    }
}

function buildRecoveryEmailBody(string $name, string $email, string $token): string
{
    $safeName = trim($name) !== '' ? trim($name) : 'Olá';

    return
        $safeName . ",\r\n\r\n" .
        "Recebemos uma solicitação para redefinir sua senha.\r\n\r\n" .
        "Codigo de recuperacao de 6 digitos: " . $token . "\r\n\r\n" .
        "Se você nao solicitou essa alteracao, ignore este email.\r\n\r\n" .
        "Email da conta: " . $email . "\r\n";
}

function buildChangeEmailBody(string $name, string $email, string $token): string
{
    $safeName = trim($name) !== '' ? trim($name) : 'Olá';

    return
        $safeName . ",\r\n\r\n" .
        "Foi solicitada uma alteracao de senha para sua conta.\r\n\r\n" .
        "Codigo de confirmacao de 6 digitos: " . $token . "\r\n\r\n" .
        "Se você nao reconhece essa acao, ignore este email.\r\n\r\n" .
        "Email da conta: " . $email . "\r\n";
}
