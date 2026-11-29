export type ErrorCode =
  | "method_not_allowed"
  | "forbidden_origin"
  | "too_large"
  | "bad_json"
  | "bad_request"
  | "unknown_id"
  | "not_configured"
  | "bad_model_output"
  | "provider_error"
  | "timeout"
  | "internal_error";

export interface Rejection {
  readonly status: number;
  readonly error: ErrorCode;
}

export type Result<T> = { readonly ok: true; readonly value: T } | { readonly ok: false; readonly rejection: Rejection };

export const reject = (status: number, error: ErrorCode): { ok: false; rejection: Rejection } => ({
  ok: false,
  rejection: { status, error },
});
