// Verbindung über einen öffentlichen MQTT-Broker, kein eigener Server nötig.
let flClient = null, flBase = "";
window.fl_open = (room, role, me) => {
  window.fl_close();
  flBase = "flutlicht-mg1/" + room + "/";
  const c = mqtt.connect("wss://broker.emqx.io:8084/mqtt", {reconnectPeriod: 0, connectTimeout: 10000});
  flClient = c;
  c.on("connect", () => c.subscribe(flBase + (role === "h" ? "h" : me), {qos: 1}, () => window.fl_cb("open")));
  c.on("message", (t, m) => window.fl_cb(m.toString()));
  c.on("error", () => window.fl_cb("error"));
  c.on("close", () => { if (flClient === c) window.fl_cb("error"); });
};
window.fl_send = (to, data) => flClient && flClient.publish(flBase + to, data, {qos: 1});
window.fl_close = () => { const c = flClient; flClient = null; if (c) c.end(true); };
