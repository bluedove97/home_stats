<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" session="false" trimDirectiveWhitespaces="true"
    import="java.io.File, java.nio.file.Files, java.util.regex.Matcher, java.util.regex.Pattern" %>
<%@ include file="/WEB-INF/auth.jspf" %>
<%!
  // Serves data.html / dockerstats.html. Visitors who are not logged in get a masked copy.
  // Masking is allow-list based: only values that are known to be safe AND have the expected
  // shape pass through. Anything new or malformed is masked.
  static final String MASK = "****";

  static final Pattern DATA_ITEM  = Pattern.compile("<div>([^:<]+):\\s*([^<]*)</div>");
  static final Pattern DOCKER_ROW = Pattern.compile("<tr><td[^>]*>([^<]*)</td><td[^>]*>([^<]*)</td></tr>");
  static final Pattern PERCENT    = Pattern.compile("\\(([\\d.]+%)\\)");

  // The System Log is for logged-in users only. Visitors get the latest entry for the cards,
  // plus date / CPU / memory % of the last 24h (144 x 10 min) for the two charts.
  static final int CHART_ENTRIES = 144;

  static String maskData(String src) {
    StringBuilder sb = new StringBuilder();
    int count = 0;
    for (String entry : src.split("<hr/>")) {
      if (count >= CHART_ENTRIES) break;
      Matcher m = DATA_ITEM.matcher(entry);
      boolean any = false;
      while (m.find()) {
        any = true;
        String key = m.group(1).trim();
        if (count > 0 && !key.equals("Check Date") && !key.equals("CPU Usage") && !key.equals("Memory Usage")) continue;
        String val = m.group(2).trim();
        sb.append("<div>").append(esc(key)).append(": ").append(maskDataValue(key, val)).append("</div> ");
      }
      if (any) { sb.append("<hr/>\n"); count++; }
    }
    return sb.toString();
  }

  static String maskDataValue(String key, String val) {
    if (key.equals("Check Date")      && val.matches("[\\d-]+ [\\d:]+")) return val;
    if (key.equals("CPU Usage")       && val.matches("[\\d.]+%"))        return val;
    if (key.equals("CPU Temperature") && val.matches("[\\d.]+\u00B0C"))  return val;
    if (key.equals("Memory Usage") || key.equals("Disk Usage") || key.equals("SSD Usage")) {
      Matcher p = PERCENT.matcher(val);
      String unit = key.equals("Memory Usage") ? "MB" : "";
      if (p.find()) return MASK + "/" + MASK + unit + " (" + p.group(1) + ")";
    }
    return MASK;
  }

  static String maskDocker(String src) {
    StringBuilder sb = new StringBuilder();
    for (String table : src.split("</table>")) {
      Matcher m = DOCKER_ROW.matcher(table);
      StringBuilder rows = new StringBuilder();
      while (m.find()) {
        String key = m.group(1).trim();
        String val = m.group(2).trim();
        boolean safe = (key.equals("CPU%") || key.equals("MEM%")) && val.matches("[\\d.]+%");
        String shown = safe ? val : key.equals("NAME") ? "********" : MASK;
        rows.append("<tr><td>").append(esc(key)).append("</td><td>").append(shown).append("</td></tr>");
      }
      if (rows.length() > 0) sb.append("<table>").append(rows).append("</table>\n");
    }
    return sb.toString();
  }

  static String esc(String s) {
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
  }
%>
<%
  response.setHeader("Cache-Control", "no-store");

  String type = request.getParameter("type");
  boolean docker = "docker".equals(type);
  if (!docker && !"data".equals(type)) {
    response.sendError(404);
    return;
  }

  File file = new File(application.getRealPath("/"), docker ? "dockerstats.html" : "data.html");
  if (!file.isFile()) {
    response.sendError(503);
    return;
  }
  String text = new String(Files.readAllBytes(file.toPath()), "UTF-8");

  boolean loggedIn = isLoggedIn(request);
  response.setHeader("X-Logged-In", loggedIn ? "1" : "0");
  out.print(loggedIn ? text : docker ? maskDocker(text) : maskData(text));
%>
