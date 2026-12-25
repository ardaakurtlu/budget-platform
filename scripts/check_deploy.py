"""Send requests during a deploy and count the ones that fail."""

import argparse
import http.client
import socket
import ssl
import sys
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor

ENVIRONMENTS = {
    "dev": ("dev.budget.localhost", 8443),
    "prod": ("prod.budget.localhost", 9443),
}
# The frontend and the API. These requests only read data.
PATHS = ("/", "/api/transactions", "/api/summary")
REQUESTS_PER_SECOND = 20
TIMEOUT_SECONDS = 5


class LocalConnection(http.client.HTTPSConnection):
    """Connect to this computer. Python on Windows cannot resolve *.localhost."""

    def connect(self):
        sock = socket.create_connection(("127.0.0.1", self.port), self.timeout)
        self.sock = self._context.wrap_socket(sock, server_hostname=self.host)


def send(host, port, path, context):
    """Send one request. Return "ok" or the reason of the failure."""
    connection = LocalConnection(
        host, port, timeout=TIMEOUT_SECONDS, context=context
    )
    try:
        connection.request("GET", path)
        response = connection.getresponse()
        response.read()
        return "ok" if response.status == 200 else f"HTTP {response.status}"
    except (OSError, http.client.HTTPException) as error:
        return type(error).__name__
    finally:
        connection.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("environment", choices=ENVIRONMENTS)
    parser.add_argument("--seconds", type=int, default=60)
    args = parser.parse_args()

    host, port = ENVIRONMENTS[args.environment]
    # The Windows certificate store already trusts our root CA.
    context = ssl.create_default_context()

    for path in PATHS:
        result = send(host, port, path, context)
        if result != "ok":
            sys.exit(f"{path} does not work before the deploy: {result}")

    total = args.seconds * REQUESTS_PER_SECOND
    print(f"Sending {total} requests to {host} in {args.seconds} seconds.")
    print("Start the deploy now.", flush=True)

    start = time.monotonic()
    failures = Counter()

    def probe(number):
        path = PATHS[number % len(PATHS)]
        sent_at = time.monotonic() - start
        result = send(host, port, path, context)
        if result != "ok":
            failures[path, result] += 1
            print(f"{sent_at:6.1f}s  {path}  {result}", flush=True)

    # Send at a fixed rate, also when earlier requests are still waiting.
    with ThreadPoolExecutor(max_workers=100) as pool:
        for number in range(total):
            time.sleep(max(0, start + number / REQUESTS_PER_SECOND - time.monotonic()))
            pool.submit(probe, number)

    failed = sum(failures.values())
    print(f"\nSent: {total}  Failed: {failed}")
    for (path, result), count in sorted(failures.items()):
        print(f"  {path}  {result}: {count}")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
