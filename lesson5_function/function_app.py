import json
import logging

import azure.functions as func

app = func.FunctionApp()


def prepare_order(text):
    """Check one order and return the text to save."""
    order = json.loads(text)            
    if "qty" not in order:
        raise ValueError("Order has no qty")
    order["status"] = "processed"
    return json.dumps(order)            


@app.service_bus_queue_trigger(
    arg_name="msg",
    queue_name="orders",                 
    connection="OrdersServiceBus",
)
@app.blob_output(
    arg_name="outfile",
    path="uploads/orders/{SequenceNumber}.json",
    connection="OrdersStorage",
)
def save_order(msg: func.ServiceBusMessage, outfile: func.Out[str]):
    text = msg.get_body().decode("utf-8")   # the message arrives as bytes
    outfile.set(prepare_order(text))        # write the file
    logging.info("Order saved")
