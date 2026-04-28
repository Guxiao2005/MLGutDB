import os
import sys
import time

from neo4j import GraphDatabase


def main() -> int:
    uri = os.getenv("NEO4J_URI", "bolt://neo4j:7687")
    user = os.getenv("NEO4J_USER", "neo4j")
    password = os.getenv("NEO4J_PASSWORD", "")
    retries = int(os.getenv("NEO4J_WAIT_RETRIES", "60"))
    interval = float(os.getenv("NEO4J_WAIT_INTERVAL", "2"))

    last_error = None

    for attempt in range(1, retries + 1):
        try:
            driver = GraphDatabase.driver(uri, auth=(user, password))
            with driver.session() as session:
                session.run("RETURN 1 AS ok").single()
            driver.close()
            print(f"[wait_for_neo4j] connected after {attempt} attempt(s)")
            return 0
        except Exception as exc:  # pragma: no cover - bootstrap script
            last_error = exc
            print(f"[wait_for_neo4j] attempt {attempt}/{retries} failed: {exc}")
            time.sleep(interval)

    print(f"[wait_for_neo4j] neo4j is unavailable: {last_error}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
