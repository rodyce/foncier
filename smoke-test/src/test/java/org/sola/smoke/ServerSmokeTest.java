package org.sola.smoke;

import org.sola.webservices.transferobjects.search.ApplicationSearchResultTO;

import java.util.HashMap;
import java.util.List;
import static org.junit.Assert.*;
import org.junit.BeforeClass;
import org.junit.Test;
import org.sola.clients.beans.security.SecurityBean;
import org.sola.services.boundary.wsclients.WSManager;
import org.sola.webservices.spatial.QueryForNavigation;

import org.sola.webservices.transferobjects.casemanagement.ApplicationTO;
import org.sola.webservices.search.ConfigMapLayerTO;
import org.sola.webservices.search.MapDefinitionTO;

/**
 * Checks a running server loaded with the test data, through the same client
 * classes the desktop applications use. Run it with:
 * {@code mvn package -DskipTests -Dsmoke.skip=false}
 */
public class ServerSmokeTest {

    private static final HashMap<String, String> CONFIG = new HashMap<String, String>();

    static HashMap<String, String> serverConfig() {
        HashMap<String, String> config = new HashMap<String, String>();
        String base = System.getProperty("smoke.server", "http://localhost:8080")
                + "/sola/webservices/";
        String[][] services = {
            {"CASE_MANAGEMENT_SERVICE_URL", "casemanagement"},
            {"REFERENCE_DATA_SERVICE_URL", "referencedata"},
            {"ADMIN_SERVICE_URL", "admin"},
            {"CADASTRE_SERVICE_URL", "cadastre"},
            {"SEARCH_SERVICE_URL", "search"},
            {"DIGITAL_ARCHIVE_URL", "digitalarchive"},
            {"SPATIAL_SERVICE_URL", "spatial"},
            {"ADMINISTRATIVE_SERVICE_URL", "administrative"},
            {"FILE_STREAMING_SERVICE_URL", "filestreaming"}};
        for (String[] s : services) {
            config.put("SOLA_WS_" + s[0], base + s[1] + "-service?wsdl");
        }
        return config;
    }

    @BeforeClass
    public static void logIn() throws Exception {
        CONFIG.putAll(serverConfig());
        assertTrue("login as test/test",
                SecurityBean.authenticate("test", "test".toCharArray(), CONFIG));
    }

    @Test
    public void referenceData() throws Exception {
        assertFalse(WSManager.getInstance().getReferenceDataService().getRequestTypes("en").isEmpty());
    }

    @Test
    public void mapDefinition() throws Exception {
        assertFalse(WSManager.getInstance().getSearchService().getMapDefinition()
                .getLayers().isEmpty());
    }

    @Test
    public void mapQueries() throws Exception {
        MapDefinitionTO map = WSManager.getInstance().getSearchService().getMapDefinition();
        int features = 0;
        for (ConfigMapLayerTO layer : map.getLayers()) {
            if (!"pojo".equals(layer.getTypeCode())) {
                continue;
            }
            QueryForNavigation query = new QueryForNavigation();
            query.setQueryName(layer.getPojoQueryName());
            query.setWest(map.getWest());
            query.setSouth(map.getSouth());
            query.setEast(map.getEast());
            query.setNorth(map.getNorth());
            query.setSrid(map.getCrsList().get(0).getSrid());
            features += WSManager.getInstance().getSpatialService()
                    .getSpatialForNavigation(query).getToAdd().size();
        }
        assertTrue("map features", features > 0);

        // Parcel nodes, as the cadastre change tools request them
        WSManager.getInstance().getCadastreService().getCadastreObjectNode(
                map.getWest(), map.getSouth(), map.getEast(), map.getNorth(),
                map.getCrsList().get(0).getSrid(), "parcel");
        WSManager.getInstance().getCadastreService().getCadastreObjectNodePotential(
                map.getWest(), map.getSouth(), map.getEast(), map.getNorth(),
                map.getCrsList().get(0).getSrid(), "parcel");
    }

    @Test
    public void applicationAndBusinessRules() throws Exception {
        List<ApplicationSearchResultTO> unassigned =
                WSManager.getInstance().getSearchService().getUnassignedApplications();
        assertFalse("unassigned applications", unassigned.isEmpty());

        ApplicationTO application = WSManager.getInstance().getCaseManagementService()
                .getApplication(unassigned.get(0).getId());
        assertNotNull(application);

        // Runs the SQL business rules for the application
        assertFalse("validation results", WSManager.getInstance().getCaseManagementService()
                .applicationActionValidate(application.getId(), application.getRowVersion())
                .isEmpty());

        assertNotNull(WSManager.getInstance().getCaseManagementService()
                .calculateFee(application).getTotalFee());
    }

    @Test
    public void administration() throws Exception {
        assertFalse(WSManager.getInstance().getAdminService().getRoles().isEmpty());
        assertFalse(WSManager.getInstance().getAdminService().getGroups().isEmpty());
    }
}
