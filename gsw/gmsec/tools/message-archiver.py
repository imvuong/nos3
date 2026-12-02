#!/usr/bin/env python3

import libgmsec_python3 as lp
import sys
import time


# ------------------------------
# Custom Callback for Messages
# ------------------------------
class MyCallback(lp.Callback):
    def __init__(self):
        super().__init__()
        self.gotMsg = False

    def on_message(self, conn, msg):
        self.gotMsg = True
        lp.log_info("Received message:\n" + msg.to_xml())
        msg.acknowledge()


# ------------------------------
# Custom Event Callback
# ------------------------------
class MyEventCallback(lp.EventCallback):
    def __init__(self):
        super().__init__()
        self.connected = False
        self.error = False

    def on_event(self, conn, status, event):
        if event == lp.Connection.Event_CONNECTION_BROKEN:
            lp.log_warning("Connection lost: " + status.get_reason())
            self.connected = False

        elif event == lp.Connection.Event_CONNECTION_SUCCESSFUL:
            lp.log_info("Connection re-established")
            self.connected = True

        elif event == lp.Connection.Event_DISPATCHER_ERROR_EVENT:
            lp.log_error("Dispatcher error: " + status.get_reason())
            self.error = True

        elif status.has_error():
            lp.log_warning("GMSEC soft-error: " + status.get_reason())

        else:
            lp.log_info("GMSEC event: " + status.get_reason())


# ------------------------------
# Main Subscriber Class
# ------------------------------
class ResilientSubscriber:
    def __init__(self):
        # Load config from command line arguments
        self.config = lp.Config(sys.argv)
        self.config.add_value("gmsec-msg-content-validate-recv", "true")

        # Initialize logging level
        level = lp.Log.from_string(self.config.get_value("loglevel", "info"))
        lp.Log.set_reporting_level(level)

        # Callbacks
        self.mcb = MyCallback()
        self.ecb = MyEventCallback()

        # Subscription topic based on schema level
        level = self.config.get_integer_value(
            "gmsec-schema-level", lp.Specification.SchemaLevel_LEVEL_0
        )
        if level == lp.Specification.SchemaLevel_LEVEL_0:
            self.subscription_topic = "C2MS.>"
        elif level == lp.Specification.SchemaLevel_LEVEL_1:
            self.subscription_topic = "C2MS-PIPE.>"
        else:
            self.subscription_topic = "GMSEC.>"

    def run(self):
        reconnect_delay = 5  # seconds
        while True:
            try:
                lp.log_info("Attempting connection to GMSEC Bus...")
                conn = lp.Connection(self.config)

                # Register EventCallback to detect connection errors
                conn.register_event_callback(lp.Connection.Event_ALL_EVENTS, self.ecb)

                # Connect to GMSEC Bus
                conn.connect()
                lp.log_info("Connected to GMSEC Bus")
                lp.log_info("API version: " + lp.Connection.get_api_version())
                lp.log_info("Middleware version: " + conn.get_library_version())

                # Subscribe with async callback
                conn.subscribe(self.subscription_topic, self.mcb)
                lp.log_info(f"Subscribed to: {self.subscription_topic}")

                # Start auto-dispatcher
                conn.start_auto_dispatch()

                # Main loop
                while not self.ecb.error:
                    # If connection lost, break to reconnect
                    if not self.ecb.connected:
                        lp.log_warning("Connection lost, will attempt reconnect...")
                        break
                    time.sleep(1)

                # Cleanup before reconnecting
                try:
                    conn.stop_auto_dispatch()
                except Exception:
                    pass
                try:
                    conn.disconnect()
                except Exception:
                    pass
                del conn

            except lp.GmsecError as e:
                lp.log_error("GMSEC Exception: " + str(e))

            lp.log_info(f"Reconnecting in {reconnect_delay} seconds...")
            time.sleep(reconnect_delay)


# ------------------------------
# Main Entry
# ------------------------------
if __name__ == "__main__":
    subscriber = ResilientSubscriber()
    subscriber.run()