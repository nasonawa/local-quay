# Local-Quay

**Description:**

This repository provides simple Docker Compose files that can be used to deploy local Quay registries for Proof of Concept (POC) and testing purposes.

## Prerequisites:

Before you begin, ensure you have the following installed and configured on your system:

1.  **Podman or Docker Compose:** Make sure either Podman Compose or Docker Compose is downloaded and available in your system's PATH.

2.  **Container Configuration:** Add the following configuration to your `~/.config/containers/containers.conf` file:

    ```
    [containers]
    base_hosts_file="none"
    ```

3.  **Host File Entry:** Quay uses `"quay-server.example.com"` as its hostname. Add the following entry to your `/etc/hosts` file:

    ```
    127.0.0.1  quay-server.example.com
    ```

**Note:** Modifying system files like `/etc/hosts` might require administrator privileges (using `sudo`).

## Steps:

1.  **Configuration:** At the root of this project, you'll find a `.env` file. You can use this file to configure the specific Quay and Clair images you want to deploy.

2.  **Running the Setup:** To start the Quay registry and any other defined services, use the appropriate command based on your container runtime:

    * **Podman:**
        ```bash
        podman-compose -f <file-name> up
        ```
    * **Docker:**
        ```bash
        docker compose -f <file-name> up -d
        ```

    Replace `<file-name>` with the specific Docker Compose file you want to use.

## Available Docker Compose Files:

| Filename                     | Components             |
| :--------------------------- | :--------------------- |
| `docker-compose.yaml`        | Quay                   |
| `clair.docker-compose.yaml`  | Quay, Clair            |
| `keycloak.docker-compose.yaml` | Quay, Keycloak (OIDC) |

## Keycloak (OIDC):

`keycloak.docker-compose.yaml` deploys Quay with [Keycloak](https://www.keycloak.org/) as an OIDC authentication provider, based on [Quay's local-dev keycloak setup](https://github.com/quay/quay/tree/master/local-dev/keycloak). Everything is served behind [Traefik](https://hub.docker.com/_/traefik) under a **single hostname** — no extra `/etc/hosts` entries beyond `quay-server.example.com`:

* Quay: `http://quay-server.example.com:8080`
* Keycloak admin console: `http://quay-server.example.com:8080/keycloak/admin` (admin/admin)
* Realm issuer: `http://quay-server.example.com:8080/keycloak/realms/quay`

Images are configured in the `.env` file: `KEYCLOAK_IMAGE` and `TRAEFIK_IMAGE`. The rootless Docker daemon socket (`DOCKER_HOST`) is set with `DOCKER_SOCKET` in `.env` and mounted read-only into Traefik for its docker provider.

The `quay` realm is imported automatically from `keycloak/quay-realm-export.json` on first startup. On the Quay login page, use the **Keycloak** provider. Pre-created users (password: `password`):

| Username         | Quay role                                  |
| :--------------- | :----------------------------------------- |
| `admin_oidc`     | Superuser (`quay-superusers`)              |
| `orgadmin_oidc`  | Superuser (`quay-superusers`)              |
| `readonly_oidc`  | Global read-only superuser (`quay-readonly`) |
| `sync_oidc`      | Member of both groups                      |
| `testuser_oidc`  | Regular user                               |
| `developer_oidc` | Regular user                               |
| `tester_oidc`    | Regular user                               |