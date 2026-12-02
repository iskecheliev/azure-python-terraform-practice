import json
import os
import sys

from azure.identity import DefaultAzureCredential
from azure.servicebus import ServiceBusClient, ServiceBusMessage

FQDN = os.environ.get("SERVICEBUS_FQDN")
TOPIC = os.environ.get("TOPIC_NAME")
SUBSCRIPTIONS = ["billing", "shipping"]

if not FQDN or not TOPIC:
    print("Set SERVICEBUS_FQDN and TOPIC_NAME first (terraform output -raw ...)")
    sys.exit(1)

order = {"order_id": 42, "qty": 3}

with ServiceBusClient(fully_qualified_namespace=FQDN, credential=DefaultAzureCredential()) as client:

    # 1. Send ONE message to the topic (not to a subscription)
    with client.get_topic_sender(topic_name=TOPIC) as sender:
        sender.send_messages(ServiceBusMessage(json.dumps(order)))
        print(f"Sent 1 message to topic '{TOPIC}'")

    # 2. Read from EACH subscription: each should have its own copy
    for sub in SUBSCRIPTIONS:
        with client.get_subscription_receiver(
            topic_name=TOPIC,
            subscription_name=sub,
            max_wait_time=5,
        ) as receiver:
            for msg in receiver.receive_messages(max_message_count=10, max_wait_time=5):
                data = json.loads(str(msg))
                print(f"[{sub}] got order {data['order_id']} (qty {data['qty']})")
                receiver.complete_message(msg)