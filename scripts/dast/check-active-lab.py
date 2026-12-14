#!/usr/bin/env python3

import json
import subprocess
import sys


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inspect(kind, name):
    result = subprocess.check_output(
        ["docker", kind, "inspect", name],
        text=True,
        timeout=30
    )

    data = json.loads(result)

    require(
        isinstance(data, list) and len(data) == 1,
        "Identificador ambiguo o inexistente"
    )

    return data[0]


def main():

    if len(sys.argv) != 7:
        print("ERROR: Argumentos incorrectos")
        return 3

    network, app, zap, owner, app_image, zap_image = sys.argv[1:]

    try:

        net = inspect("network", network)

        require(
            net["Internal"] is True,
            "La red no es interna"
        )

        require(
            net["Driver"] == "bridge",
            "Controlador de red inesperado"
        )

        require(
            net["Labels"]["devsecops.owner"] == owner,
            "Propietario de red incorrecto"
        )

        print("PASS: Red interna y propiedad verificadas")

        container_ids = set()

        for name, image in [
            (app, app_image),
            (zap, zap_image)
        ]:

            container = inspect("container", name)
            expected_image = inspect("image", image)

            host = container["HostConfig"]
            config = container["Config"]
            settings = container["NetworkSettings"]

            require(
                container["Image"] == expected_image["Id"],
                f"{name}: imagen incorrecta"
            )

            require(
                config["Labels"]["devsecops.owner"] == owner,
                f"{name}: propietario incorrecto"
            )

            require(
                host["Privileged"] is False,
                f"{name}: contenedor privilegiado"
            )

            require(
                host["PublishAllPorts"] is False,
                f"{name}: publicacion automatica de puertos"
            )

            require(
                not host.get("PortBindings"),
                f"{name}: puertos publicados"
            )

            require(
                not any((settings.get("Ports") or {}).values()),
                f"{name}: puerto publicado en ejecucion"
            )

            require(
                "ALL" in (host.get("CapDrop") or []),
                f"{name}: capacidades no eliminadas"
            )

            require(
                not host.get("CapAdd"),
                f"{name}: capacidades adicionales"
            )

            options = host.get("SecurityOpt") or []

            require(
                any(option in options for option in [
                    "no-new-privileges",
                    "no-new-privileges=true",
                    "no-new-privileges:true"
                ]),
                f"{name}: falta no-new-privileges"
            )

            networks = settings["Networks"]

            require(
                set(networks) == {network},
                f"{name}: conexion a redes adicionales"
            )

            require(
                networks[network]["NetworkID"] == net["Id"],
                f"{name}: identificador de red incorrecto"
            )

            require(
                container["State"]["Running"] is True,
                f"{name}: contenedor detenido"
            )

            require(
                not host.get("Binds"),
                f"{name}: montaje directo del anfitrion"
            )

            if name == app:

                aliases = networks[network].get("Aliases") or []

                require(
                    "juice-shop" in aliases,
                    "Alias de aplicacion incorrecto"
                )

            container_ids.add(container["Id"])

            print(f"PASS: {name}")
            print("  Imagen fijada: OK")
            print("  Propiedad: OK")
            print("  Privilegios: OK")
            print("  Puertos publicados: Ninguno")
            print("  Red exclusiva: OK")

        require(
            set(net.get("Containers") or {}) == container_ids,
            "Existen contenedores adicionales en la red"
        )

        print("PASS: Miembros exclusivos de la red")
        print("RESULTADO: AISLAMIENTO VERIFICADO")

        return 0

    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        AttributeError,
        subprocess.SubprocessError
    ) as error:

        print(f"ERROR: {error}")
        print("RESULTADO: LABORATORIO BLOQUEADO")

        return 3


if __name__ == "__main__":
    sys.exit(main())
