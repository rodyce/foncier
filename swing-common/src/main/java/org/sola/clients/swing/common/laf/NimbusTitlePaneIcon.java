/**
 * ******************************************************************************************
 * Copyright (C) 2014 - Food and Agriculture Organization of the United Nations
 * (FAO). All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,this
 * list of conditions and the following disclaimer. 2. Redistributions in binary
 * form must reproduce the above copyright notice,this list of conditions and
 * the following disclaimer in the documentation and/or other materials provided
 * with the distribution. 3. Neither the name of FAO nor the names of its
 * contributors may be used to endorse or promote products derived from this
 * software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT,STRICT LIABILITY,OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING
 * IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 * POSSIBILITY OF SUCH DAMAGE.
 * *********************************************************************************************
 */
package org.sola.clients.swing.common.laf;

import javax.swing.Painter;
import javax.swing.*;
import java.awt.*;

/**
 * An icon that delegates to a painter.
 *
 * Extracted from nimbus look and feel then transformed to load InternalFrame 
 * icon's without the JDK internal classes
 */

/**
* Sourced from https://weblogs.java.net/blogs/Anthra
* @author Brennenraedts Benjamin
*/

public class NimbusTitlePaneIcon implements Icon {
    private final int width;
    private final int height;
    private final String prefix;
    private final String key;
    private final NimbusTitlePane pane;

    NimbusTitlePaneIcon(String prefix, String key, NimbusTitlePane pane, int w, int h) {
        this.width = w;
        this.height = h;
        this.prefix = prefix;
        this.key = key;
        this.pane = pane;
    }

    @Override
    public void paintIcon(Component c, Graphics g, int x, int y) {
        Painter painter = (Painter) UIManager.get(getKey(c));
        if (painter == null) {
            painter = (Painter) UIManager.get(prefix + "[Enabled]." + key);
        }
        if (painter != null) {
            JComponent jc = (c instanceof JComponent) ? (JComponent) c : null;
            Graphics2D gfx = (Graphics2D) g;
            gfx.translate(x, y);
            painter.paint(gfx, jc, width, height);
            gfx.translate(-x, -y);
        }
    }

    /** Name of the Nimbus painter for the current state of the button and window. */
    private String getKey(Component c) {
        String state = "Enabled";
        if (c instanceof AbstractButton) {
            ButtonModel model = ((AbstractButton) c).getModel();
            if (!model.isEnabled()) {
                state = "Disabled";
            } else if (model.isPressed()) {
                state = "Pressed";
            } else if (model.isRollover()) {
                state = "MouseOver";
            }
        }
        Window window = pane.getWindow();
        StringBuilder result = new StringBuilder(prefix).append("[").append(state);
        if (window != null) {
            if (prefix.contains("maximizeButton") && window instanceof Frame
                    && ((Frame) window).getExtendedState() == Frame.MAXIMIZED_BOTH) {
                result.append("+WindowMaximized");
            }
            if (!window.isFocused()) {
                result.append("+WindowNotFocused");
            }
        }
        return result.append("].").append(key).toString();
    }

    @Override
    public int getIconWidth() {
        return width;
    }

    @Override
    public int getIconHeight() {
        return height;
    }
}
