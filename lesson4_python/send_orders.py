import os
import sys

from azure.identity import DefaultAzureCredential
from azure.servicebus import ServiceBusClient, ServiceBusMessage

FQDN = os.environ.get("SERVICEBUS_FQDN")
QUEUE = "orders"

if not FQDN:
    print("SERVICEBUS_FQDN is not set.")
    sys.exit(1)  # blank 1: which exit code means "failed"?

credential = DefaultAzureCredential()

with ServiceBusClient(fully_qualified_namespace=FQDN, credential=credential) as client:
    with client.get_queue_sender(queue_name=QUEUE) as sender:
        for i in range(1, 13):  # 1 to 12: the last number is not included
            sender.send_messages(ServiceBusMessage(f"order {i}"))  # blank 2: send one message
        print("Sent 12 messages")
