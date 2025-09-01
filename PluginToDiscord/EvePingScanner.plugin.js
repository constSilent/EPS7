/**
 * @name         EvePingScanner
 * @version      6.0.1-Luna-stable (14.08.2025)
 * @description  Discord plugin that automatically detects and handles pings in channels.
 * @author       Dev: Jayzen | Co-Dev / QA: GlassBlunt
 * @source       https://github.com/Kickunio/evepingscanner
 * @license      Proprietary — Personal Use Only
 * @license-text Copyright (c) 2025 Jayzen & contributors. All rights reserved.
 *               Permission is granted to download and run this plugin solely for
 *               your personal, non-commercial use on your own devices.
 *               You MAY NOT:
 *                 – copy, redistribute, publish, or make publicly available,
 *                 – modify, adapt, translate, reverse engineer, or create derivatives,
 *                 – use in any commercial, organizational, or production context.
 *               Any other use requires prior written permission from the author.
 * @spdx         LicenseRef-EvePingScanner-Personal-Use
 */
// SPDX-License-Identifier: LicenseRef-EvePingScanner-Personal-Use


const PLUGIN_ID = "kanaly";
const FILE_KEY = "kanaly";

module.exports = class EvePingScanner {
  constructor() {
    this.heartbeatInterval = null;
    this.socket = null;
    this.state = { messages: [] };
  }

  start() {
    this.interval = setInterval(() => this.injectMenu(), 300);

    this.socket = new WebSocket("ws://localhost:5000/ws");
    this.socket.addEventListener("message", (event) => {
      try {
        const data = JSON.parse(event.data);
        if (
          data &&
          typeof data === "object" &&
          "from" in data &&
          "message" in data &&
          "id" in data
        ) {
          this.state.messages.push(data);
        }
      } catch (err) {
        console.error("[WS] Failed to parse message", err);
      }
    });

    document.addEventListener(
      "keydown",
      (this._keyListener = (e) => {
        if (e.ctrlKey && e.shiftKey && e.key.toLowerCase() === "p") {
          this._showSavedChannelsPopup();
        }
      })
    );

    BdApi.showToast("🔔 EvePingScanner aktywny", { type: "info" });

    this.dispatcher = BdApi.findModule((m) => m.dispatch && m.subscribe);
    if (!this.dispatcher) {
      console.error("[Ping] Dispatcher not found!");
      return;
    }

    this.sentMessageIds = new Set();
    this.openedPingMessageIds = new Set();
    this.messagesWithButtons = new Set(); // NOWE: Śledzenie wiadomości z przyciskami
    this.processedMessageIds = new Set();

    this.listener = (event) => {
      if (
        event.type === "MESSAGE_CREATE" &&
        event.message &&
        !this.sentMessageIds.has(event.message.id)
      ) {
        const saved = BdApi.Data.load(PLUGIN_ID, FILE_KEY) || [];
        const isWatched = saved.some((c) => c.id === event.message.channel_id);
        if (!isWatched) return;

        console.log(`[DEBUG] === NOWA WIADOMOŚĆ ===`);
        console.log(`[DEBUG] ID: ${event.message.id}`);
        console.log(`[DEBUG] Autor: ${event.message.author?.username || 'unknown'}`);
        console.log(`[DEBUG] Bot: ${event.message.author?.bot}`);
        console.log(`[DEBUG] Webhook ID: ${event.message.webhook_id || 'brak'}`);
        console.log(`[DEBUG] Embeds: ${event.message.embeds?.length || 0}`);
        console.log(`[DEBUG] Content: ${event.message.content || 'brak'}`);

        const isBot = event.message.author?.bot === true;
        const hasEmbeds = event.message.embeds && event.message.embeds.length > 0;
        const isWebhook = event.message.webhook_id;
        const isLikelyWebhook = isWebhook || hasEmbeds;

        if (isLikelyWebhook) {
          console.log(`[Webhook] 🎯 WYKRYTO WEBHOOK/EMBED w wiadomości ${event.message.id}`);
          setTimeout(() => {
            this._autoReadWebhook(event.message.channel_id, event.message.guild_id, event.message.id);
          }, 2000);
        } else if (!isBot) {
          // NOWA LOGIKA: Sprawdź czy wiadomość ma przycisk "Open Ping"
          setTimeout(async () => {
            const hasOpenPingButton = await this._checkForOpenPingButton(event.message.channel_id, event.message.guild_id, event.message.id);
            
            if (hasOpenPingButton) {
              console.log(`[OpenPing] 🔘 Wykryto wiadomość z przyciskiem Open Ping: ${event.message.id}`);
              this.messagesWithButtons.add(event.message.id);
              // NIE wysyłaj oryginalnej wiadomości - czekaj na ephemeral
            } else {
              console.log(`[Ping] 📝 Zwykła wiadomość bez przycisków: ${event.message.id}`);
              this.sendPing(event.message);
            }
          }, 1000);
        } else {
          console.log(`[DEBUG] 🤖 Wiadomość od bota - ignoruję`);
        }

        // ZAWSZE sprawdź przycisk "Open Ping" dla WSZYSTKICH wiadomości
        setTimeout(() => {
          this._tryAutoOpenPing(event.message.channel_id, event.message.guild_id);
        }, 3000);

        this.sentMessageIds.add(event.message.id);
        console.log(`[DEBUG] === KONIEC WIADOMOŚCI ===`);
      }
    };

    this.dispatcher.subscribe("MESSAGE_CREATE", this.listener);
    this.startHeartbeat();
    console.log("[Ping] Listener active");
  }

  stop() {
    clearInterval(this.interval);
    document.removeEventListener("keydown", this._keyListener);

    if (this.dispatcher && this.listener) {
      this.dispatcher.unsubscribe("MESSAGE_CREATE", this.listener);
      console.log("[Ping] Listener stopped");
    }

    if (this.socket) {
      this.socket.close();
      this.socket = null;
    }
    
    this.stopHeartbeat();
  }

  startHeartbeat() {
    this.heartbeatInterval = setInterval(() => {
      fetch("http://localhost:5000/heartbeat", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ status: "alive" })
      }).catch(() => {
        // Ignoruj błędy heartbeat
      });
    }, 5000);
    console.log("[Heartbeat] Started");
  }

  stopHeartbeat() {
    if (this.heartbeatInterval) {
      clearInterval(this.heartbeatInterval);
      this.heartbeatInterval = null;
      console.log("[Heartbeat] Stopped");
    }
  }

  // NOWA FUNKCJA: Sprawdź czy wiadomość ma przycisk "Open Ping"
  async _checkForOpenPingButton(channelId, guildId, messageId) {
    const wait = (ms) => new Promise((r) => setTimeout(r, ms));
    
    console.log(`[OpenPingCheck] Sprawdzam przycisk dla wiadomości ${messageId}`);
    
    // Przejdź na serwer i kanał
    const serverBtn = document.querySelector(`[data-list-item-id="guildsnav___${guildId}"]`);
    if (serverBtn) serverBtn.click();
    
    await wait(500);
    
    const channelBtn = document.querySelector(`[data-list-item-id="channels___${channelId}"]`);
    if (channelBtn) channelBtn.click();
    
    await wait(1000);
    
    // Znajdź wiadomość i sprawdź przycisk
    const messages = [...document.querySelectorAll('[class*="messageListItem"]')];
    const msg = messages[messages.length - 1]; // Ostatnia wiadomość
    
    if (msg) {
      const button = [...msg.querySelectorAll("button")].find((btn) =>
        btn.textContent?.trim().toLowerCase() === "open ping"
      );
      
      if (button) {
        console.log(`[OpenPingCheck] ✅ Znaleziono przycisk Open Ping w wiadomości ${messageId}`);
        return true;
      }
    }
    
    console.log(`[OpenPingCheck] ❌ Brak przycisku Open Ping w wiadomości ${messageId}`);
    return false;
  }

  _autoReadWebhook(channelId, guildId, messageId) {
    const wait = (ms) => new Promise((r) => setTimeout(r, ms));

    console.log(`[Webhook] === ROZPOCZYNAM ODCZYT WEBHOOK ===`);
    console.log(`[Webhook] Serwer: ${guildId}, Kanał: ${channelId}, Wiadomość: ${messageId}`);

    const serverBtn = document.querySelector(`[data-list-item-id="guildsnav___${guildId}"]`);
    if (serverBtn) {
      serverBtn.click();
      console.log(`[Webhook] ✅ Kliknięto serwer ${guildId}`);
    }

    setTimeout(async () => {
      const channelBtn = document.querySelector(`[data-list-item-id="channels___${channelId}"]`);
      if (channelBtn) {
        channelBtn.click();
        console.log(`[Webhook] ✅ Kliknięto kanał ${channelId}`);
      }

      console.log(`[Webhook] ⏳ Czekam 2s na załadowanie kanału...`);
      await wait(2000);

      console.log(`[Webhook] 🔍 Szukam wiadomości ${messageId}...`);
      
      let messageElement = null;
      const selectors = [
        `[id^="chat-messages-"][id$="${messageId}"]`,
        `[id*="${messageId}"]`,
        `[data-list-item-id*="${messageId}"]`
      ];

      for (const selector of selectors) {
        messageElement = document.querySelector(selector);
        if (messageElement) {
          console.log(`[Webhook] ✅ Znaleziono element wiadomości przez selektor: ${selector}`);
          break;
        }
      }

      if (!messageElement) {
        console.warn(`[Webhook] ❌ Nie znaleziono elementu wiadomości ${messageId}`);
        return;
      }

      const elementId =
        messageElement.getAttribute("id") ||
        messageElement.dataset?.listItemId ||
        messageElement.dataset?.messageId;
      if (!elementId || !elementId.includes(messageId)) {
        console.warn(`[Webhook] ❌ Niezgodne ID elementu: ${elementId}`);
        return;
      }

      const text = messageElement.textContent?.toLowerCase() || "";
      const hasEphemeralMarker =
        text.includes("only you can see this") ||
        text.includes("tylko ty możesz to zobaczyć");
      if (hasEphemeralMarker) {
        console.log(`[Webhook] 👻 Wykryto ephemeral w wiadomości ${messageId} - pomijam`);
        return;
      }

      const openPingButton = [...messageElement.querySelectorAll("button")].find(
        (btn) => btn.textContent?.trim().toLowerCase() === "open ping"
      );
      if (openPingButton) {
        console.log(
          `[Webhook] 🔘 Wykryto przycisk Open Ping w webhooku ${messageId}`
        );
        this.messagesWithButtons.add(messageId);
        return;
      }

      const content = await this._getWebhookContentFromDOM(
        messageElement,
        messageId
      );

      if (content) {
        console.log(`[Webhook] ✅ Odczytano treść (${content.length} znaków)`);

        const saved = BdApi.Data.load(PLUGIN_ID, FILE_KEY) || [];
        const channel = saved.find((c) => c.id === channelId);
        const channelName = channel ? channel.name : "webhook";

        let displayName = "Webhook";
        const authorSelectors = ['[class*="username__"]', '[class*="author__"]', '[class*="headerText__"]'];

        for (const selector of authorSelectors) {
          const authorElement = messageElement.querySelector(selector);
          if (authorElement && authorElement.textContent.trim()) {
            displayName = authorElement.textContent.trim();
            break;
          }
        }

        const fullMessage = `[${displayName}]: ${content}`;

        const sent = await this._sendToBackend({
          from: channelName,
          message: fullMessage,
          id: messageId,
        });
        if (sent) {
          console.log("[Webhook] ✅ WYSŁANO DO GUI!");
        }
      }

      console.log(`[Webhook] === KONIEC ODCZYTU WEBHOOK ===`);
    }, 1500);
  }

  async _getWebhookContentFromDOM(messageElement, messageId) {
    console.log(`[WebhookReader] Rozpoczynam odczyt treści...`);
    await new Promise(r => setTimeout(r, 500));

    const selectors = [
      '[class*="markup__"]',
      '[class*="embedTitle__"]',
      '[class*="embedDescription__"]',
      '[class*="embedField__"]',
      '[class*="embedFieldName__"]',
      '[class*="embedFieldValue__"]',
      '[class*="messageContent__"]',
      '[class*="content__"]'
    ];

    const contentParts = [];
    
    for (const selector of selectors) {
      const elements = messageElement.querySelectorAll(selector);
      elements.forEach((el) => {
        const clone = el.cloneNode(true);
        clone.querySelectorAll('[style*="display: none"], [class*="timestamp__"]').forEach(hidden => hidden.remove());
        
        const text = clone.textContent?.trim();
        if (text && text.length > 0 && !contentParts.includes(text)) {
          contentParts.push(text);
        }
      });
    }

    if (contentParts.length === 0) {
      const allText = messageElement.textContent?.trim();
      if (allText && allText.length > 0) {
        contentParts.push(allText);
      }
    }

    if (contentParts.length === 0) {
      console.warn(`[WebhookReader] ❌ Nie znaleziono żadnej treści tekstowej`);
      return null;
    }

    const result = contentParts.join('\n\n');
    console.log(`[WebhookReader] ✅ Odczytano ${contentParts.length} części, łącznie ${result.length} znaków`);
    return result;
  }

  _tryAutoOpenPing(channelId, guildId) {
    const wait = (ms) => new Promise((r) => setTimeout(r, ms));

    const serverBtn = document.querySelector(`[data-list-item-id="guildsnav___${guildId}"]`);
    if (serverBtn) serverBtn.click();

    setTimeout(async () => {
      const channelBtn = document.querySelector(`[data-list-item-id="channels___${channelId}"]`);
      if (channelBtn) channelBtn.click();

      setTimeout(() => {
        window.blur();
        try {
          const { remote } = window.require("electron");
          remote.BrowserWindow.getFocusedWindow().blur();
        } catch (e) {}
      }, 30);

      await wait(1000);

      const messages = [...document.querySelectorAll('[class*="messageListItem"]')];
      const msg = messages[messages.length - 1];
      if (!msg) return;

      const messageId = msg.getAttribute("id") || msg.dataset.listItemId || msg.dataset.messageId;
      const button = [...msg.querySelectorAll("button")].find((btn) =>
        btn.textContent?.trim().toLowerCase() === "open ping"
      );
      
      if (button && messageId && !this.openedPingMessageIds.has(messageId)) {
        this.openedPingMessageIds.add(messageId);
        console.log("✅ Automatycznie klikam 'Open Ping' w wiadomości", messageId);
        button.scrollIntoView({ behavior: "smooth", block: "center" });
        button.dispatchEvent(new MouseEvent("click", { bubbles: true }));
        this._observeEphemeral(channelId);
      }
    }, 1200);
  }

  _observeEphemeral(currentChannelId) {
    const chat = document.querySelector('[class*="chatContent"]');
    if (!chat) return console.warn("❌ Nie znaleziono kontenera czatu");

    const observer = new MutationObserver((mutations) => {
      for (const mutation of mutations) {
        for (const node of mutation.addedNodes) {
          if (!(node instanceof HTMLElement)) continue;

          const txt = node.textContent?.toLowerCase() || "";
          const isEphemeral =
            txt.includes("tylko ty możesz to zobaczyć") ||
            txt.includes("only you can see this");
          const contents = [...node.querySelectorAll('[class*="messageContent"]')];
          const last = contents.at(-1)?.textContent;

          if (isEphemeral && last) {
            console.log("📩 EPHEMERAL: Wysyłam TYLKO ukrytą wiadomość:");
            console.log(last);

            const saved = BdApi.Data.load(PLUGIN_ID, FILE_KEY) || [];
            const channel = saved.find(c => c.id === currentChannelId);
            const channelName = channel ? channel.name : "ephemeral";
            const messageId = node.getAttribute("id") || node.dataset?.messageId || node.dataset?.listItemId;

            this._sendToBackend({
              from: channelName,
              message: last,
              id: messageId,
            }).then(sent => {
              if (sent) {
                console.log("[Ephemeral] ✅ Wysłano TYLKO ephemeral:", last.substring(0, 100));
              }
            });
          }
        }
      }
    });

    observer.observe(chat, { childList: true, subtree: true });
    setTimeout(() => observer.disconnect(), 10000);
  }

  async _getFullMessageContentFromDOM(messageId) {
    await new Promise((r) => setTimeout(r, 500));

    const messageElement = document.querySelector(
      `[id^="chat-messages-"][id$="${messageId}"]`
    );
    if (!messageElement) {
      console.warn(
        `[DOMReader] Nie znaleziono elementu dla wiadomości ${messageId}`
      );
      return null;
    }

    const markupSelector = '[class*="markup__"]';
    const embedSelectors = [
      '[class*="embedTitle__"]',
      '[class*="embedDescription__"]',
      '[class*="embedField__"]',
    ];

    let elements = messageElement.querySelectorAll(markupSelector);
    if (elements.length === 0) {
      elements = messageElement.querySelectorAll(embedSelectors.join(', '));
    }

    const contentParts = [];
    elements.forEach((el) => {
      const clone = el.cloneNode(true);
      clone
        .querySelectorAll('[style*="display: none"], [class*="timestamp__"]')
        .forEach((hidden) => hidden.remove());

      let text = clone.textContent || "";
      text = text.replace(/[^\S\n]+/g, " ").trim();
      if (text) {
        contentParts.push(text);
      }
    });

    if (contentParts.length === 0) {
      console.warn(
        `[DOMReader] Nie znaleziono żadnej treści tekstowej w wiadomości ${messageId}`
      );
      return null;
    }

    const uniqueLines = [
      ...new Set(
        contentParts
          .flatMap((part) => part.split(/\n+/))
          .map((line) => line.trim())
          .filter(Boolean)
      ),
    ];

    return uniqueLines.join("\n");
  }

  async _sendToBackend(payload) {
    const id = payload.id || payload.messageId;
    if (id) {
      if (this.processedMessageIds.has(id)) {
        console.log(`[Send] Duplicate id ${id}, skipping`);
        return false;
      }
      this.processedMessageIds.add(id);
    }
    try {
      await fetch("http://localhost:5000/ping", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      return true;
    } catch (err) {
      console.error("[Send] Error sending ping:", err);
      return false;
    }
  }

  async sendPing(message) {
    const displayName =
      message.member?.nick ||
      message.author.global_name ||
      message.author.username;
    
    const content = await this._getFullMessageContentFromDOM(message.id);

    if (!content) {
      console.warn(`[Ping] Nie udało się odczytać treści z DOM dla wiadomości ${message.id}. Ignoruję.`);
      return;
    }

    const fullMessage = `[${displayName}]: ${content}`;

    const saved = BdApi.Data.load(PLUGIN_ID, FILE_KEY) || [];
    const channel = saved.find((c) => c.id === message.channel_id);
    const channelName = channel ? channel.name : "unknown";

    const sent = await this._sendToBackend({
      from: channelName,
      message: fullMessage,
      id: message.id,
    });
    if (sent) {
      console.log("[Ping] Sent via DOM:", fullMessage);
    }
  }

  injectMenu() {
    const menu = document.querySelector('[role="menu"]');
    if (
      !menu ||
      menu.querySelector("#ping-button") ||
      menu.querySelector("#remove-ping") ||
      menu.querySelector("#show-list")
    )
      return;

    const scroller = menu.querySelector(".scroller_c1e9c4");
    if (!scroller) return;

    const styleBase = scroller.querySelector('[role="menuitem"]');
    if (!styleBase) return;

    const group = document.createElement("div");
    group.setAttribute("role", "group");

    const channel = this._getCurrentChannel();
    if (!channel) return;

    const saved = BdApi.Data.load(PLUGIN_ID, FILE_KEY) || [];
    const exists = saved.find((e) => e.id === channel.id);

    const createItem = (
      labelText,
      id,
      onClick,
      colorClass = "colorDefault_c1e9c4"
    ) => {
      const item = document.createElement("div");
      item.className = styleBase.className
        .replace(/disabled_\w+/g, "")
        .replace(/color\w+_c1e9c4/g, colorClass);
      item.setAttribute("role", "menuitem");
      item.id = id;
      item.style.cursor = "pointer";

      const label = document.createElement("div");
      label.className = "label_c1e9c4";
      label.textContent = labelText;
      item.appendChild(label);

      item.addEventListener("mouseenter", () =>
        item.classList.add("focused_c1e9c4")
      );
      item.addEventListener("mouseleave", () =>
        item.classList.remove("focused_c1e9c4")
      );
      item.onclick = () => onClick(channel);

      return item;
    };

    if (!exists) {
      group.appendChild(
        createItem("🔔 Dodaj do ping", "ping-button", (ch) => {
          saved.push(ch);
          BdApi.Data.save(PLUGIN_ID, FILE_KEY, saved);
          BdApi.showToast(`✅ Dodano: ${ch.name}`, { type: "success" });
        })
      );
    } else {
      group.appendChild(
        createItem(
          "🗑️ Usuń z ping",
          "remove-ping",
          (ch) => {
            const updated = saved.filter((c) => c.id !== ch.id);
            BdApi.Data.save(PLUGIN_ID, FILE_KEY, updated);
            BdApi.showToast(`🗑️ Usunięto: ${ch.name}`, { type: "warning" });
          },
          "colorDanger_c1e9c4"
        )
      );
    }

    group.appendChild(
      createItem("📋 Pokaż listę pingowanych", "show-list", () => {
        this._showSavedChannelsPopup();
      })
    );

    scroller.appendChild(group);
  }

  _getCurrentChannel() {
    const menu = document.querySelector('[role="menu"]');
    if (!menu) return null;
    const fiber = Object.values(menu).find((v) => v?.return);
    if (!fiber) return null;

    const visited = new WeakSet();
    const scan = (node) => {
      if (!node || visited.has(node)) return null;
      visited.add(node);

      const channel = node.memoizedProps?.channel;
      if (channel && channel.id && channel.guild_id) {
        return { id: channel.id, name: channel.name, guildId: channel.guild_id };
      }

      return scan(node.child) || scan(node.sibling) || scan(node.return);
    };

    return scan(fiber);
  }

  _showSavedChannelsPopup() {
    const saved = BdApi.Data.load(PLUGIN_ID, FILE_KEY) || [];
    if (saved.length === 0) {
      BdApi.showToast("📭 Brak zapisanych kanałów", { type: "info" });
      return;
    }

    let listHtml = saved.map((c) => `• ${c.name} (${c.id})`).join("<br>");

    const content = BdApi.React.createElement("div", {
      dangerouslySetInnerHTML: {
        __html: `<span style=\"color:red\">Znaleziono ${saved.length} kanałów:<br><br>${listHtml}</span>`,
      },
    });

    BdApi.UI.showConfirmationModal("📋 Zapisane kanały", content, {
      confirmText: "Zamknij",
      cancelText: "🧹 Wyczyść listę",
      danger: true,
      onCancel: () => {
        BdApi.Data.save(PLUGIN_ID, FILE_KEY, []);
        BdApi.showToast("🧹 Lista kanałów wyczyszczona", { type: "warning" });
      },
    });
  }
};

