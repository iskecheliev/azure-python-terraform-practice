import json
import os
import sys

from azure.identity import DefaultAzureCredential
from azure.servicebus import ServiceBusClient, ServiceBusMessage

FQDN = os.environ.get("SERVICEBUS_FQDN")

if not FQDN:
    print("SERVICEBUS_FQDN is not set.")
    sys.exit(1)

orders = [
    {"id": 1, "qty": 2},
    {"id": 2, "qty": 5},
    {"id": 3},  # bad order: no qty
]

credential = DefaultAzureCredential()

with ServiceBusClient(fully_qualified_namespace=FQDN, credential=credential) as client:
    with client.get_queue_sender(queue_name="orders") as sender:  # blank 1: which queue does the function read?
        for order in orders:
            text = json.dumps(order)  # blank 2: dictionary -> text
            sender.send_messages(ServiceBusMessage(text))
            print("Sent:", text)
