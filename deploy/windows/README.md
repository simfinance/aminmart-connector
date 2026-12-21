# Aminmart Connector - Windows Portable Runtime

Fixed listener: TCP 4514 on 0.0.0.0.
Client URL: http://SERVER-LAN-IP:4514/api/transaksi-cashless

No port availability check or automatic port selection is performed. If another process owns TCP 4514, Apache cannot bind and will report the failure in its error log.

## Portable layout

Extract the package to any writable local folder, for example D:\\Apps\\AminmartConnector:

```text
AminmartConnector/
├── application/              # Laravel project root
├── runtime/
│   ├── apache/
│   │   ├── bin/httpd.exe
│   │   ├── modules/
│   │   └── conf/
│   └── php/
│       ├── php-cgi.exe
│       ├── php.exe
│       └── ext/
├── deploy/windows/
└── logs/
```

Apache and PHP binaries are not committed to this repository. The release bundle must include a compatible Windows Apache build with mod_proxy, mod_proxy_fcgi, mod_rewrite and the standard modules referenced in the template, plus PHP 8.2+ with Laravel-required extensions (fileinfo, mbstring, openssl, etc.).

## Setup

1. Put the Laravel project in application/.
2. Put Apache and PHP runtime files in the locations above.
3. Create application/.env from .env.example.
4. Configure APP_ENV=production, APP_DEBUG=false, APP_URL=http://SERVER-LAN-IP:4514, AMINMART_DATABASE_PATH and AMINMART_INDEX_PATH.
5. Run deploy\\windows\\install.bat.
6. Run deploy\\windows\\start.bat.

The scripts resolve paths relative to the package root. C: is not required. No XAMPP configuration is edited and no MySQL service is started.

## Operations

- install.bat generates the Apache configuration using the current package location.
- start.bat starts PHP FastCGI and this package's Apache.
- stop.bat stops this package's Apache instance and PHP FastCGI process.
- status.bat displays the saved PHP process state.

The Apache listener binds to 0.0.0.0:4514 so the service follows the server's configured LAN IPv4 address without hardcoding an IP. Configure Windows Firewall to allow inbound TCP 4514 only from the trusted internal network. This unauthenticated endpoint must not be exposed to the public internet.

## Source data safety

Keep the POS MyISAM source outside this package and configure AMINMART_DATABASE_PATH accordingly. Keep AMINMART_INDEX_PATH, Laravel storage, logs, cache and temporary files outside the POS source directory. Original MyISAM files remain read-only.

## Important runtime note

The launcher scripts provide the portable hosting scaffold. They have not been executed on the target POS Windows/XAMPP environment. Validate the Apache distribution's module filenames and PHP FastCGI compatibility when assembling the actual binary bundle.
