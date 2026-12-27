package org.sola.smoke;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;
import org.junit.Test;
import org.sola.clients.beans.security.SecurityBean;
import org.sola.services.boundary.wsclients.WSManager;
import org.sola.services.boundary.wsclients.exception.WebServiceClientException;

/**
 * Login checks that depend on what happened earlier in the same JVM.
 */
public class WrongPasswordSmokeTest {

    private static boolean login(String password) {
        try {
            return SecurityBean.authenticate("test", password.toCharArray(),
                    ServerSmokeTest.serverConfig());
        } catch (WebServiceClientException refused) {
            // the server answers a wrong password with a fault
            return false;
        }
    }

    @Test
    public void wrongPasswordIsRejectedBeforeAndAfterALogin() throws Exception {
        assertFalse("first attempt", login("wrong"));
        assertTrue("correct password after a failed attempt", login("test"));
        assertFalse("wrong password after a successful login", login("wrong"));
        // the session of the successful login is still usable
        assertFalse(WSManager.getInstance().getAdminService().getRoles().isEmpty());
    }
}
