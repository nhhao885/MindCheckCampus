/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_STUDENT_APP_URL?: string;
  readonly VITE_SCHOOL_PORTAL_URL?: string;
  readonly VITE_ANDROID_APK_URL?: string;
  readonly VITE_WINDOWS_ZIP_URL?: string;
  readonly VITE_API_BASE_URL?: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}
