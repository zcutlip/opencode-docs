# CLI Commands Errata

Analysis of OpenCode's v2 command definitions in `packages/cli/src/commands/commands.ts` against official docs (`cli.md`, `commands.md`) reveals four undocumented CLI commands, one undocumented subcommand, one undocumented flag on the `serve` command, and a description discrepancy. The v2 preview command tree is defined using `Spec.make()` patterns in a single file that is not fully reflected in the current documentation.

---

## Undocumented Command: `opencode service`

The entire `service` command family is absent from official docs. This manages a background server process — distinct from the `serve` command which starts a headless API server.

```bash
opencode service start      # Start the background server
opencode service stop       # Stop the background server
opencode service restart    # Restart the background server
opencode service status     # Show background server status
opencode service password   # Get or set the server password (with optional value argument)
```

### Subcommands

| Subcommand  | Description                             |
| ----------- | --------------------------------------- |
| `start`     | Start the background server             |
| `stop`      | Stop the background server              |
| `restart`   | Restart the background server           |
| `status`    | Show background server status           |
| `password`  | Get or set the server password          |

The `password` subcommand accepts an optional positional argument `value` — when omitted it prints the current password; when provided it sets a new one.

(searched: cli.md, commands.md — not found in any)
(source: packages/cli/src/commands/commands.ts:30-42)

---

## Undocumented Command: `opencode api`

Make a request to the running server. Completely absent from docs.

```bash
opencode api <operation> [data]
opencode api GET /api/status
opencode api listModels --data '{"provider":"anthropic"}'
```

### Arguments

| Argument      | Type   | Description                                             |
| ------------- | ------ | ------------------------------------------------------- |
| `request`     | string | OpenAPI operation ID, or HTTP method + path (1-2 args)  |
| `data`        | string | Request body (optional, `--data` / `-d`)                |

### Flags

| Flag        | Type   | Description                                      |
| ----------- | ------ | ------------------------------------------------ |
| `--data`    | string | Request body (alias: `-d`)                       |
| `--header`  | string | Request header in `name:value` form (alias: `-H`, at most 100) |
| `--param`   | string | OpenAPI path or query parameter (key=value form) |

The `request` argument is variadic: pass one value for an OpenAPI operation ID, or two for an HTTP method + path pair (e.g., `GET /api/status`).

(searched: cli.md, commands.md — not found in any)
(source: packages/cli/src/commands/commands.ts:9-24)

---

## Undocumented Command: `opencode migrate`

Migrate v1 data to v2 format. Runs as a standalone migration step between major data format versions.

```bash
opencode migrate
```

No flags or arguments. A one-shot command for upgrading existing data stores from the previous major version layout.

(searched: cli.md, commands.md — not found in any)
(source: packages/cli/src/commands/commands.ts:29)

---

## Undocumented Subcommand: `opencode debug agents`

The `debug` command is documented in `cli.md` (line 599-605) as "Debugging and troubleshooting tools" with the usage `opencode debug [command]`, but its child command `debug agents` is not mentioned anywhere.

```bash
opencode debug agents
```

Lists all available agents. Useful for verifying agent registration and configuration during troubleshooting.

**Note:** There is also a `debug config` subcommand mentioned briefly in `config.md:242`, but `debug agents` is not documented in any official doc file.

(searched: cli.md — debug section does not list `agents` subcommand)
(source: packages/cli/src/commands/commands.ts:27)

---

## Undocumented `serve` Flag: `--register`

The `opencode serve` command in the v2 command tree has a `--register` flag that is not documented anywhere. The official docs for `serve` list `--port`, `--hostname`, `--mdns`, `--mdns-domain`, and `--cors`, but omit `--register`.

```bash
opencode serve --register
```

| Flag          | Type    | Default | Description                                |
| ------------- | ------- | ------- | ------------------------------------------ |
| `--register`  | boolean | false   | Register the server for service discovery  |

This flag enables server registration for discovery purposes, distinct from mDNS-based discovery. Defaults to `false`.

(searched: cli.md serve section — flag table does not include `--register`)
(source: packages/cli/src/commands/commands.ts:48)

---

## Corrections: `serve` Description

Official docs state `serve` as "Start a headless OpenCode server for API access" (`cli.md:384`), but the source code description is "Start the v2 API server" (`packages/cli/src/commands/commands.ts:44`). The docs omit the v2 qualifier, which is relevant because this is a preview command distinct from the original server implementation. Users expecting the previous server behavior may encounter different API paths or parameter handling.

The docs also list `--mdns`, `--mdns-domain`, and `--cors` as flags for `serve`, but these are not present in the v2 commands source (`commands.ts`). The v2 source only defines `--hostname` (default `127.0.0.1`), `--port` (optional integer), and `--register` (boolean, default `false`). This suggests the docs may describe a different implementation of `serve`.

(source: packages/cli/src/commands/commands.ts:43-50, cli.md:382-401)
