<%@ page language="java" contentType="application/json; charset=UTF-8" pageEncoding="UTF-8" session="false" trimDirectiveWhitespaces="true"
    import="java.security.MessageDigest, java.net.InetAddress, java.util.HashMap, java.util.Map" %>
<%@ include file="/WEB-INF/auth.jspf" %>
<%!
  // Login / logout. POST only: action=login (id, pw) or action=logout.
  // Every 5 failures from one address lock it: 5 min, then 30 min, then 2 hours each time.
  // A successful login, or 24 hours without a failure, clears the record.
  static final int    MAX_FAILS = 5;
  static final long[] LOCK_MS   = { 5 * 60 * 1000L, 30 * 60 * 1000L, 2 * 60 * 60 * 1000L };
  static final long   FORGET_MS = 24 * 60 * 60 * 1000L;
  static final int    MAX_CLIENTS = 10000;

  // client -> { total failures, time of last failure, locked until }
  private final Map<String, long[]> clients = new HashMap<String, long[]>();

  // Constant-time comparison
  static boolean same(String a, String b) throws java.io.IOException {
    return MessageDigest.isEqual((a == null ? "" : a).getBytes("UTF-8"), b.getBytes("UTF-8"));
  }

  // Real visitor address. nginx puts it in X-Real-IP; the header is trusted only when the
  // direct peer is on a private network (nginx), never when it comes straight from the internet.
  static String clientOf(HttpServletRequest req) throws java.io.IOException {
    InetAddress peer = InetAddress.getByName(req.getRemoteAddr());
    String real = req.getHeader("X-Real-IP");
    if (real != null && (peer.isLoopbackAddress() || peer.isSiteLocalAddress())) {
      // Accept IP literals only, so no DNS lookup and no log injection is possible.
      if (real.matches("\\d{1,3}(\\.\\d{1,3}){3}") || real.matches("[0-9a-fA-F]*:[0-9a-fA-F:.]+")) {
        try { peer = InetAddress.getByName(real); } catch (java.net.UnknownHostException e) { /* keep peer */ }
      }
    }
    byte[] b = peer.getAddress();
    if (b.length == 4) return peer.getHostAddress();
    // One IPv6 user owns a whole /64 network, so count it as a single client.
    StringBuilder sb = new StringBuilder();
    for (int i = 0; i < 8; i += 2) sb.append(String.format("%x:", ((b[i] & 255) << 8) | (b[i + 1] & 255)));
    return sb.append(":/64").toString();
  }

  // Check and count in one synchronized step, so parallel requests cannot slip past the limit.
  // Returns 0 = success, -1 = wrong id/pw, >0 = locked for that many ms.
  synchronized long attempt(String client, boolean correct) {
    long now = System.currentTimeMillis();
    long[] c = clients.get(client);
    if (c != null && now - c[1] > FORGET_MS) { clients.remove(client); c = null; }
    if (c != null && c[2] > now) return c[2] - now;
    if (correct) { clients.remove(client); return 0; }

    if (c == null) {
      if (clients.size() >= MAX_CLIENTS) dropOldest();
      c = new long[3];
      clients.put(client, c);
    }
    c[0]++;
    c[1] = now;
    boolean lock = c[0] % MAX_FAILS == 0;
    long ms = lock ? LOCK_MS[(int) Math.min(c[0] / MAX_FAILS, LOCK_MS.length) - 1] : 0;
    if (lock) c[2] = now + ms;
    // stdout -> visible with "docker logs". The typed id is not logged (it may be a mistyped password).
    System.out.println(new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new java.util.Date(now))
        + " [LOGIN FAIL] ip=" + client + " count=" + c[0] + (lock ? " locked=" + ms / 1000 + "s" : ""));
    return lock ? ms : -1;
  }

  private void dropOldest() {
    String oldest = null;
    long t = Long.MAX_VALUE;
    for (Map.Entry<String, long[]> e : clients.entrySet()) {
      if (e.getValue()[1] < t) { t = e.getValue()[1]; oldest = e.getKey(); }
    }
    clients.remove(oldest);
  }
%>
<%
  request.setCharacterEncoding("UTF-8");
  response.setHeader("Cache-Control", "no-store");

  // The custom header cannot be sent by a form on another site, which blocks forged requests.
  if (!"POST".equals(request.getMethod()) || request.getHeader("X-Requested-With") == null) {
    response.setStatus(405);
    out.print("{\"result\":\"bad_request\"}");
    return;
  }

  String action = request.getParameter("action");

  if ("logout".equals(action)) {
    HttpSession s = request.getSession(false);
    if (s != null) s.invalidate();
    out.print("{\"result\":\"ok\"}");
    return;
  }

  if (!"login".equals(action) || !loginEnabled()) {
    response.setStatus(404);
    out.print("{\"result\":\"unavailable\"}");
    return;
  }

  boolean idOk = same(request.getParameter("id"), System.getenv("HOME_ID"));
  boolean pwOk = same(request.getParameter("pw"), System.getenv("HOME_PW"));
  long result = attempt(clientOf(request), idOk & pwOk);
  if (result > 0) {
    response.setStatus(429);
    response.setHeader("Retry-After", String.valueOf((result + 999) / 1000));
    out.print("{\"result\":\"locked\"}");
    return;
  }
  if (result < 0) {
    response.setStatus(401);
    out.print("{\"result\":\"invalid\"}");
    return;
  }

  HttpSession old = request.getSession(false);
  if (old != null) old.invalidate();          // always start a fresh session id
  HttpSession s = request.getSession(true);
  s.setMaxInactiveInterval(30 * 60);
  s.setAttribute("home.auth", bootToken(application));
  out.print("{\"result\":\"ok\"}");
%>
