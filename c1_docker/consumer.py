import os
import sys

from azure.identity import DefaultAzureCredential
from azure.servicebus import ServiceBusClient

FQDN = os.environ.get("SERVICEBUS_FQDN")                    # same env var name as in Lesson 4
QUEUE = os.environ.get("QUEUE_NAME", "orders")  # 2nd argument = default if not set

if not FQDN:
    print("SERVICEBUS_FQDN is not set. Pass it with: docker run -e SERVICEBUS_FQDN=...")
    sys.exit(1)                               # hint: success or failure?

credential = DefaultAzureCredential()
print(f"Listening on {FQDN}, queue {QUEUE} ...")

with ServiceBusClient(fully_qualified_namespace=FQDN, credential=credential) as client:
    with client.get_queue_receiver(queue_name=QUEUE) as receiver:
        for msg in receiver:            # no max_wait_time = wait forever
            print(f"Received: {msg}")
            receiver.complete_message(msg)           # hint: tell Service Bus "done, delete it"