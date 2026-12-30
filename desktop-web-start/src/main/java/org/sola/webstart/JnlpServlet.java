package org.sola.webstart;

import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.time.Instant;
import java.util.HashMap;
import java.util.Map;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.NodeList;

/**
 * Serves the Web Start files under {@code /webstart}. Fills in the server's own
 * addresses in the launch (JNLP) files, and resolves requests for a given
 * version of a JAR through {@code lib/version.xml}.
 * <p>
 * Replaces the webstart-jnlp-servlet, which only runs on the old
 * {@code javax.servlet} API.
 */
public class JnlpServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final String ROOT = "/webstart";

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        String path = request.getPathInfo();
        if (path == null || path.contains("..")) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }
        String version = request.getParameter("version-id");
        if (version != null && path.endsWith(".jar")) {
            path = versionedPath(path, version);
            if (path == null) {
                response.sendError(HttpServletResponse.SC_NOT_FOUND);
                return;
            }
            response.setHeader("x-java-jnlp-version-id", version);
        } else if (path.endsWith(".jar")
                && getServletContext().getResource(ROOT + path) == null) {
            // A running client may ask for a JAR by its plain name, for example to
            // read a configuration file inside it. OpenWebStart on Windows does.
            path = anyVersionPath(path);
            if (path == null) {
                response.sendError(HttpServletResponse.SC_NOT_FOUND);
                return;
            }
        }
        try (InputStream in = getServletContext().getResourceAsStream(ROOT + path)) {
            if (in == null) {
                response.sendError(HttpServletResponse.SC_NOT_FOUND);
            } else if (path.endsWith(".jnlp")) {
                sendJnlp(request, response, path, new String(readAll(in), "UTF-8"));
            } else {
                response.setContentType(path.endsWith(".jar")
                        ? "application/java-archive" : getServletContext().getMimeType(path));
                in.transferTo(response.getOutputStream());
            }
        }
    }

    private void sendJnlp(HttpServletRequest request, HttpServletResponse response,
            String path, String template) throws IOException {
        // The build puts a "TS: <time>" line first. It dates the file and is not part of it.
        if (template.startsWith("TS:")) {
            int end = template.indexOf('\n');
            response.setDateHeader("Last-Modified",
                    parseTimestamp(template.substring(3, end).trim()));
            template = template.substring(end + 1);
        }
        String url = request.getRequestURL().toString();
        String context = url.substring(0, url.indexOf(request.getContextPath() + ROOT))
                + request.getContextPath();
        String jnlp = template
                .replace("$$codebase", context + ROOT + "/")
                .replace("$$context", context)
                .replace("$$name", path.substring(path.lastIndexOf('/') + 1))
                .replace("$$hostname", request.getServerName());
        byte[] body = jnlp.getBytes("UTF-8");
        response.setContentType("application/x-java-jnlp-file");
        response.setContentLength(body.length);
        response.getOutputStream().write(body);
    }

    private static long parseTimestamp(String value) {
        return Instant.parse(value.replace(' ', 'T')).toEpochMilli();
    }

    /** The file holding the requested version of a JAR, or null. */
    private String versionedPath(String path, String version) throws IOException {
        String directory = path.substring(0, path.lastIndexOf('/') + 1);
        String file = readVersions(directory).get(path.substring(directory.length()) + ' ' + version);
        return file == null ? null : directory + file;
    }

    /** The file holding a JAR whatever its version, or null. */
    private String anyVersionPath(String path) throws IOException {
        String directory = path.substring(0, path.lastIndexOf('/') + 1);
        String key = path.substring(directory.length()) + ' ';
        // The build packages one version of each JAR
        for (Map.Entry<String, String> entry : readVersions(directory).entrySet()) {
            if (entry.getKey().startsWith(key)) {
                return directory + entry.getValue();
            }
        }
        return null;
    }

    private Map<String, String> readVersions(String directory) throws IOException {
        Map<String, String> result = new HashMap<>();
        try (InputStream in = getServletContext()
                .getResourceAsStream(ROOT + directory + "version.xml")) {
            if (in == null) {
                return result;
            }
            DocumentBuilderFactory factory = DocumentBuilderFactory.newInstance();
            factory.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
            Document document = factory.newDocumentBuilder().parse(in);
            NodeList resources = document.getElementsByTagName("resource");
            for (int i = 0; i < resources.getLength(); i++) {
                Element resource = (Element) resources.item(i);
                result.put(text(resource, "name") + ' ' + text(resource, "version-id"),
                        text(resource, "file"));
            }
            return result;
        } catch (Exception ex) {
            throw new IOException("Cannot read version.xml", ex);
        }
    }

    private static String text(Element parent, String tag) {
        return parent.getElementsByTagName(tag).item(0).getTextContent().trim();
    }

    private static byte[] readAll(InputStream in) throws IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        in.transferTo(out);
        return out.toByteArray();
    }
}
