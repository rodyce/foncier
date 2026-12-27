package org.sola.smoke;

import static org.junit.Assert.assertFalse;
import org.junit.Test;
import org.sola.clients.beans.security.SecurityBean;
import org.sola.services.boundary.wsclients.exception.WebServiceClientException;

/**
 * Must run in its own JVM: after one successful login the client reuses its
 * search service, and a later login is checked with the earlier credentials.
 */
public class WrongPasswordSmokeTest {

    @Test
    public void serverRejectsWrongPassword() throws Exception {
        try {
            assertFalse(SecurityBean.authenticate("test", "wrong".toCharArray(),
                    ServerSmokeTest.serverConfig()));
        } catch (WebServiceClientException expected) {
            // the server answers with a fault
        }
    }
}
