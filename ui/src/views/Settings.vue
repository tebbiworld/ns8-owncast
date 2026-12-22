<!--
  Copyright (C) 2026 tebbi
  SPDX-License-Identifier: GPL-3.0-or-later
-->
<template>
  <cv-grid fullWidth>
    <cv-row>
      <cv-column class="page-title"><h2>{{ $t("settings.title") }}</h2></cv-column>
    </cv-row>
    <cv-row v-if="error.getConfiguration">
      <cv-column>
        <NsInlineNotification kind="error" :title="$t('action.get-configuration')" :description="error.getConfiguration" :showCloseButton="false" />
      </cv-column>
    </cv-row>
    <cv-row>
      <cv-column>
        <cv-tile light>
          <!-- Live state -->
          <NsInlineNotification
            v-if="!loading.getConfiguration"
            :kind="running ? 'success' : 'info'"
            :title="running ? $t('settings.status_running') : $t('settings.status_stopped')"
            :showCloseButton="false"
            class="info-tile"
          />
          <div v-if="!loading.getConfiguration && web_url" class="links">
            <a :href="web_url" target="_blank" rel="noopener">{{ $t("settings.open_web") }}: {{ web_url }}</a>
          </div>

          <cv-form @submit.prevent="configureModule">
            <!-- Web -->
            <h4 class="section-first">{{ $t("settings.web_section") }}</h4>
            <cv-text-input
              :label="$t('settings.web_host')"
              v-model.trim="web_host"
              :placeholder="$t('settings.web_host_placeholder')"
              :helper-text="$t('settings.web_host_helper')"
              :disabled="busy"
              :invalid-message="$t(error.web_host)"
              ref="web_host"
              class="field"
            ></cv-text-input>
            <cv-toggle value="lets_encrypt" :label="$t('settings.lets_encrypt')" v-model="lets_encrypt" :disabled="busy" class="toggle">
              <template slot="text-left">{{ $t("settings.disabled") }}</template>
              <template slot="text-right">{{ $t("settings.enabled") }}</template>
            </cv-toggle>
            <cv-toggle value="http2https" :label="$t('settings.http2https')" v-model="http2https" :disabled="busy" class="toggle">
              <template slot="text-left">{{ $t("settings.disabled") }}</template>
              <template slot="text-right">{{ $t("settings.enabled") }}</template>
            </cv-toggle>

            <!-- Ingest -->
            <h4 class="section">{{ $t("settings.ingest_section") }}</h4>
            <div class="bx--label">{{ $t("settings.ingest_reach") }}</div>
            <cv-radio-group vertical class="field">
              <cv-radio-button
                :name="'ingest_reach_' + uid"
                value="public"
                :checked="ingest_reach === 'public'"
                :label="$t('settings.ingest_public')"
                :disabled="busy"
                @change="ingest_reach = 'public'"
              />
              <cv-radio-button
                :name="'ingest_reach_' + uid"
                value="lan"
                :checked="ingest_reach === 'lan'"
                :label="$t('settings.ingest_lan')"
                :disabled="busy"
                @change="ingest_reach = 'lan'"
              />
            </cv-radio-group>
            <div class="bx--form__helper-text">{{ $t("settings.ingest_reach_helper") }}</div>
            <p class="note">
              {{ $t("settings.ingest_url_note") }}
              <code class="code">{{ ingest_url }}</code>
            </p>

            <!-- Admin protection -->
            <h4 class="section">{{ $t("settings.admin_section") }}</h4>
            <div class="bx--label">{{ $t("settings.admin_access") }}</div>
            <cv-radio-group vertical class="field">
              <cv-radio-button
                :name="'admin_access_' + uid"
                value="public"
                :checked="admin_access === 'public'"
                :label="$t('settings.admin_public')"
                :disabled="busy"
                @change="admin_access = 'public'"
              />
              <cv-radio-button
                :name="'admin_access_' + uid"
                value="internal"
                :checked="admin_access === 'internal'"
                :label="$t('settings.admin_internal')"
                :disabled="busy"
                @change="admin_access = 'internal'"
              />
            </cv-radio-group>
            <div class="bx--form__helper-text">{{ $t("settings.admin_access_helper") }}</div>

            <template v-if="admin_access === 'internal'">
              <div class="bx--label allowlist-label">{{ $t("settings.admin_allowlist") }}</div>
              <div class="bx--form__helper-text">{{ $t("settings.admin_allowlist_helper") }}</div>
              <div v-for="(cidr, index) in admin_allowlist" :key="index" class="allowlist-row">
                <cv-text-input
                  :label="''"
                  v-model.trim="admin_allowlist[index]"
                  :placeholder="$t('settings.admin_allowlist_placeholder')"
                  :disabled="busy"
                  class="allowlist-input"
                ></cv-text-input>
                <NsButton
                  kind="ghost"
                  :icon="TrashCan20"
                  :iconDescription="$t('settings.allowlist_remove')"
                  :disabled="busy || admin_allowlist.length <= 1"
                  @click.prevent="removeAllowlistRow(index)"
                >
                  {{ $t("settings.allowlist_remove") }}
                </NsButton>
              </div>
              <NsButton kind="ghost" :icon="Add20" :disabled="busy" @click.prevent="addAllowlistRow" class="add-row">
                {{ $t("settings.allowlist_add") }}
              </NsButton>
              <div v-if="error.admin_allowlist" class="bx--form-requirement allowlist-error">
                {{ $t("settings." + error.admin_allowlist.key) }}{{ error.admin_allowlist.detail }}
              </div>
            </template>

            <!-- Secrets -->
            <h4 class="section">{{ $t("settings.secrets_section") }}</h4>
            <div class="bx--form__helper-text">{{ $t("settings.secrets_helper") }}</div>
            <cv-text-input
              type="password"
              :label="$t('settings.stream_key')"
              v-model.trim="stream_key"
              :placeholder="$t('settings.secret_keep')"
              :helper-text="$t('settings.stream_key_helper')"
              :password-hide-label="$t('settings.hide')"
              :password-show-label="$t('settings.show')"
              :disabled="busy"
              :invalid-message="$t(error.stream_key)"
              class="field"
            ></cv-text-input>
            <cv-text-input
              type="password"
              :label="$t('settings.admin_password')"
              v-model.trim="admin_password"
              :placeholder="$t('settings.secret_keep')"
              :helper-text="$t('settings.admin_password_helper')"
              :password-hide-label="$t('settings.hide')"
              :password-show-label="$t('settings.show')"
              :disabled="busy"
              :invalid-message="$t(error.admin_password)"
              class="field"
            ></cv-text-input>

            <cv-row v-if="error.configureModule">
              <cv-column>
                <NsInlineNotification kind="error" :title="$t('action.configure-module')" :description="error.configureModule" :showCloseButton="false" />
              </cv-column>
            </cv-row>
            <NsButton kind="primary" :icon="Save20" :loading="loading.configureModule" :disabled="busy">{{ $t("settings.save") }}</NsButton>
          </cv-form>
        </cv-tile>
      </cv-column>
    </cv-row>
  </cv-grid>
</template>

<script>
import to from "await-to-js";
import { mapState } from "vuex";
import { QueryParamService, UtilService, TaskService, IconService, PageTitleService } from "@nethserver/ns8-ui-lib";

// FQDN: at least one dot, only letters, digits, dot and hyphen (mirrors ns8-gophish).
const HOST_RE = /^[A-Za-z0-9.-]+$/;
// IPv4 or IPv6 network with optional prefix (mirrors the backend schema pattern).
const CIDR_RE = /^([0-9]{1,3}\.){3}[0-9]{1,3}(\/[0-9]{1,2})?$|^([0-9a-fA-F:]+)(\/[0-9]{1,3})?$/;
const DEFAULT_ALLOWLIST = "172.17.0.0/24";

export default {
  name: "Settings",
  mixins: [TaskService, IconService, UtilService, QueryParamService, PageTitleService],
  pageTitle() {
    return this.$t("settings.title") + " - " + this.appName;
  },
  data() {
    return {
      q: { page: "settings" },
      urlCheckInterval: null,
      uid: this.getUuid(),
      web_host: "",
      web_url: "",
      http2https: true,
      lets_encrypt: true,
      ingest_reach: "lan",
      admin_access: "internal",
      admin_allowlist: [DEFAULT_ALLOWLIST],
      stream_key: "",
      admin_password: "",
      running: false,
      loading: { getConfiguration: false, configureModule: false },
      error: {
        getConfiguration: "",
        configureModule: "",
        web_host: "",
        stream_key: "",
        admin_password: "",
        // admin_allowlist holds { key, detail } because it is not bound to a single input
        admin_allowlist: null,
      },
    };
  },
  computed: {
    ...mapState(["instanceName", "core", "appName"]),
    busy() {
      return this.loading.getConfiguration || this.loading.configureModule;
    },
    ingest_url() {
      return "rtmp://" + (this.web_host || "<web-host>") + ":1935/live";
    },
  },
  beforeRouteEnter(to, from, next) {
    next((vm) => {
      vm.watchQueryData(vm);
      vm.urlCheckInterval = vm.initUrlBindingForApp(vm, vm.q.page);
    });
  },
  beforeRouteLeave(to, from, next) {
    clearInterval(this.urlCheckInterval);
    next();
  },
  created() {
    this.getConfiguration();
  },
  methods: {
    addAllowlistRow() {
      this.admin_allowlist.push("");
    },
    removeAllowlistRow(index) {
      this.admin_allowlist.splice(index, 1);
      if (!this.admin_allowlist.length) this.admin_allowlist.push("");
    },
    async getConfiguration() {
      this.loading.getConfiguration = true;
      this.error.getConfiguration = "";
      const taskAction = "get-configuration";
      const eventId = this.getUuid();
      this.core.$root.$once(`${taskAction}-aborted-${eventId}`, this.getConfigurationAborted);
      this.core.$root.$once(`${taskAction}-completed-${eventId}`, this.getConfigurationCompleted);
      const res = await to(this.createModuleTaskForApp(this.instanceName, { action: taskAction, extra: { title: this.$t("action." + taskAction), isNotificationHidden: true, eventId } }));
      const err = res[0];
      if (err) {
        this.error.getConfiguration = this.getErrorMessage(err);
        this.loading.getConfiguration = false;
      }
    },
    getConfigurationAborted(taskResult, taskContext) {
      console.error(`${taskContext.action} aborted`, taskResult);
      this.error.getConfiguration = this.$t("error.generic_error");
      this.loading.getConfiguration = false;
    },
    getConfigurationCompleted(taskContext, taskResult) {
      this.loading.getConfiguration = false;
      const c = taskResult.output;
      this.web_host = c.web_host || "";
      this.web_url = c.web_url || "";
      this.http2https = c.http2https !== false;
      this.lets_encrypt = !!c.lets_encrypt;
      this.ingest_reach = c.ingest_reach === "public" ? "public" : "lan";
      this.admin_access = c.admin_access === "public" ? "public" : "internal";
      const allow = Array.isArray(c.admin_allowlist) ? c.admin_allowlist.filter((e) => e) : [];
      this.admin_allowlist = allow.length ? allow.slice() : [DEFAULT_ALLOWLIST];
      // Secrets are never returned: the password fields always start empty.
      this.stream_key = "";
      this.admin_password = "";
      this.running = !!c.running;
    },
    cleanAllowlist() {
      return this.admin_allowlist.map((c) => c.trim()).filter((c) => c.length > 0);
    },
    validateConfigureModule() {
      this.clearErrors(this);
      this.error.admin_allowlist = null;
      let ok = true;
      const fail = (field, msg) => {
        this.error[field] = msg;
        if (ok && this.$refs[field]) this.focusElement(field);
        ok = false;
      };
      if (!this.web_host) {
        fail("web_host", "common.required");
      } else if (!(/\./.test(this.web_host) && HOST_RE.test(this.web_host))) {
        fail("web_host", "settings.invalid_host");
      }
      if (this.admin_access === "internal") {
        const allow = this.cleanAllowlist();
        if (!allow.length) {
          this.error.admin_allowlist = { key: "allowlist_required_when_internal", detail: "" };
          ok = false;
        } else {
          const bad = allow.find((c) => !CIDR_RE.test(c));
          if (bad) {
            this.error.admin_allowlist = { key: "invalid_cidr", detail: " (" + bad + ")" };
            ok = false;
          }
        }
      }
      return ok;
    },
    configureModuleValidationFailed(validationErrors) {
      this.loading.configureModule = false;
      let focusSet = false;
      for (const e of validationErrors) {
        if (e.field === "(root)") continue;
        if (e.field === "admin_allowlist") {
          const detail = e.value && typeof e.value === "string" ? " (" + e.value + ")" : "";
          this.error.admin_allowlist = { key: e.error, detail };
          continue;
        }
        const detail = e.value && typeof e.value === "string" ? ` (${e.value})` : "";
        this.error[e.field] = this.$t("settings." + e.error) + detail;
        if (!focusSet && this.$refs[e.field]) {
          this.focusElement(e.field);
          focusSet = true;
        }
      }
    },
    async configureModule() {
      if (!this.validateConfigureModule()) return;
      this.loading.configureModule = true;
      const taskAction = "configure-module";
      const eventId = this.getUuid();
      this.core.$root.$once(`${taskAction}-aborted-${eventId}`, this.configureModuleAborted);
      this.core.$root.$once(`${taskAction}-validation-failed-${eventId}`, this.configureModuleValidationFailed);
      this.core.$root.$once(`${taskAction}-completed-${eventId}`, this.configureModuleCompleted);
      const data = {
        web_host: this.web_host,
        http2https: this.http2https,
        lets_encrypt: this.lets_encrypt,
        ingest_reach: this.ingest_reach,
        admin_access: this.admin_access,
        admin_allowlist: this.cleanAllowlist(),
        // Empty means "keep the stored value" on the backend.
        stream_key: this.stream_key,
        admin_password: this.admin_password,
      };
      const res = await to(this.createModuleTaskForApp(this.instanceName, {
        action: taskAction,
        data,
        extra: { title: this.$t("settings.configure_instance", { instance: this.instanceName }), description: this.$t("common.processing"), eventId },
      }));
      const err = res[0];
      if (err) {
        this.error.configureModule = this.getErrorMessage(err);
        this.loading.configureModule = false;
      }
    },
    configureModuleAborted(taskResult, taskContext) {
      console.error(`${taskContext.action} aborted`, taskResult);
      this.error.configureModule = this.$t("error.generic_error");
      this.loading.configureModule = false;
    },
    configureModuleCompleted() {
      this.loading.configureModule = false;
      this.getConfiguration();
    },
  },
};
</script>

<style scoped lang="scss">
@import "../styles/carbon-utils";
.field { margin-top: $spacing-06; }
.toggle { margin-top: $spacing-06; }
.info-tile { margin-top: $spacing-06; }
.links { margin-top: $spacing-04; }
.section-first { margin-top: $spacing-06; margin-bottom: $spacing-03; }
.section { margin-top: $spacing-07; margin-bottom: $spacing-03; }
.note { margin-top: $spacing-05; font-size: .875rem; line-height: 1.5; }
.code { user-select: all; font-weight: 600; white-space: nowrap; }
.allowlist-label { margin-top: $spacing-05; }
.allowlist-row { display: flex; align-items: flex-end; gap: $spacing-05; margin-top: $spacing-03; }
.allowlist-input { flex: 1 1 auto; }
.add-row { margin-top: $spacing-04; }
.allowlist-error { margin-top: $spacing-03; }
</style>
