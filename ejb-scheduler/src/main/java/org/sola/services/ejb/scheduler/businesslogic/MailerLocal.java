package org.sola.services.ejb.scheduler.businesslogic;

import jakarta.ejb.Local;

@Local
public interface MailerLocal {
    void init();
}
