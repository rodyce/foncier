package org.sola.webstart;

import java.io.IOException;
import java.io.InputStream;
import javax.servlet.Filter;
import javax.servlet.FilterChain;
import javax.servlet.FilterConfig;
import javax.servlet.ServletContext;
import javax.servlet.ServletException;
import javax.servlet.ServletRequest;
import javax.servlet.ServletResponse;
import javax.servlet.http.HttpServletRequest;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.Element;
import org.w3c.dom.NodeList;

/**
 * A running client may ask for a JAR by its plain name, for example to read a
 * configuration file inside it. OpenWebStart on Windows does. The Web Start
 * servlet only finds a versioned JAR when the request names the version, so
 * this adds the version listed in {@code version.xml}.
 */
public class PlainJarNameFilter implements Filter {

    private ServletContext context;

    @Override
    public void init(FilterConfig config) {
        context = config.getServletContext();
    }

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest http = (HttpServletRequest) request;
        String path = http.getRequestURI().substring(http.getContextPath().length());
        if (path.endsWith(".jar") && !path.contains("..")
                && request.getParameter("version-id") == null
                && context.getResource(path) == null) {
            String version = findVersion(path);
            if (version != null) {
                request.getRequestDispatcher(path + "?version-id=" + version)
                        .forward(request, response);
                return;
            }
        }
        chain.doFilter(request, response);
    }

    /** The version of the JAR listed in the version.xml next to it, or null. */
    private String findVersion(String path) throws ServletException {
        int slash = path.lastIndexOf('/') + 1;
        InputStream in = context.getResourceAsStream(path.substring(0, slash) + "version.xml");
        if (in == null) {
            return null;
        }
        try {
            try {
                DocumentBuilderFactory factory = DocumentBuilderFactory.newInstance();
                factory.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
                NodeList resources = factory.newDocumentBuilder().parse(in)
                        .getElementsByTagName("resource");
                // The build packages one version of each JAR
                for (int i = 0; i < resources.getLength(); i++) {
                    Element resource = (Element) resources.item(i);
                    if (text(resource, "name").equals(path.substring(slash))) {
                        return text(resource, "version-id");
                    }
                }
                return null;
            } finally {
                in.close();
            }
        } catch (Exception ex) {
            throw new ServletException("Cannot read version.xml", ex);
        }
    }

    private static String text(Element parent, String tag) {
        return parent.getElementsByTagName(tag).item(0).getTextContent().trim();
    }

    @Override
    public void destroy() {
    }
}
