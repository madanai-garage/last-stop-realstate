"use client";

import { useState } from "react";
import { KeyRound, Mail, Phone } from "lucide-react";
import { createSupabaseBrowserClient } from "@/lib/supabase/client";

export default function LoginPage() {
  const [channel, setChannel] = useState<"phone" | "email">("phone");
  const [identifier, setIdentifier] = useState("");
  const [otp, setOtp] = useState("");
  const [step, setStep] = useState<"request" | "verify">("request");
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  async function handleSendOtp(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setMessage(null);
    setLoading(true);
    try {
      const supabase = createSupabaseBrowserClient();
      const res =
        channel === "phone"
          ? await supabase.auth.signInWithOtp({ phone: identifier })
          : await supabase.auth.signInWithOtp({ email: identifier });

      if (res.error) throw res.error;
      setStep("verify");
      setMessage(`OTP sent to ${identifier}.`);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to send OTP");
    } finally {
      setLoading(false);
    }
  }

  async function handleVerifyOtp(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setMessage(null);
    setLoading(true);
    try {
      const supabase = createSupabaseBrowserClient();
      const res =
        channel === "phone"
          ? await supabase.auth.verifyOtp({
              phone: identifier,
              token: otp,
              type: "sms",
            })
          : await supabase.auth.verifyOtp({
              email: identifier,
              token: otp,
              type: "email",
            });

      if (res.error) throw res.error;
      setMessage("Signed in successfully. Redirecting to dashboard...");
      window.location.href = "/dashboard";
    } catch (err) {
      setError(err instanceof Error ? err.message : "OTP verification failed");
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="mx-auto max-w-md px-4 py-14">
      <div className="rounded-2xl border border-slate-200 bg-white p-7 shadow-sm">
        <div className="flex items-center gap-2 text-indigo-600">
          <KeyRound className="h-5 w-5" />
          <span className="text-xs font-semibold uppercase tracking-wide">
            Single Login · Role-Based Access
          </span>
        </div>
        <h1 className="mt-2 text-2xl font-bold text-slate-900">Sign in with OTP</h1>
        <p className="mt-1 text-sm text-slate-600">
          One login works across Tenant, PG Operator, Property Owner, Guest, Buyer, and Staff
          roles.
        </p>

        <div className="mt-5 grid grid-cols-2 gap-2 rounded-lg bg-slate-100 p-1 text-sm font-medium">
          <button
            type="button"
            onClick={() => {
              setChannel("phone");
              setStep("request");
              setError(null);
            }}
            className={`flex items-center justify-center gap-1.5 rounded-md py-2 ${
              channel === "phone" ? "bg-white text-slate-900 shadow-sm" : "text-slate-600"
            }`}
          >
            <Phone className="h-4 w-4" />
            Mobile OTP
          </button>
          <button
            type="button"
            onClick={() => {
              setChannel("email");
              setStep("request");
              setError(null);
            }}
            className={`flex items-center justify-center gap-1.5 rounded-md py-2 ${
              channel === "email" ? "bg-white text-slate-900 shadow-sm" : "text-slate-600"
            }`}
          >
            <Mail className="h-4 w-4" />
            Email OTP
          </button>
        </div>

        {step === "request" ? (
          <form onSubmit={handleSendOtp} className="mt-5 space-y-4">
            <div>
              <label className="block text-sm font-medium text-slate-700">
                {channel === "phone" ? "Phone Number (E.164)" : "Email Address"}
              </label>
              <input
                type={channel === "phone" ? "tel" : "email"}
                required
                placeholder={channel === "phone" ? "+919876543210" : "you@example.com"}
                value={identifier}
                onChange={(e) => setIdentifier(e.target.value)}
                className="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2 text-sm outline-none focus:border-indigo-500"
              />
            </div>
            <button
              type="submit"
              disabled={loading}
              className="w-full rounded-lg bg-indigo-600 py-2.5 text-sm font-semibold text-white hover:bg-indigo-700 disabled:opacity-60"
            >
              {loading ? "Sending OTP..." : "Send OTP"}
            </button>
          </form>
        ) : (
          <form onSubmit={handleVerifyOtp} className="mt-5 space-y-4">
            <div>
              <label className="block text-sm font-medium text-slate-700">
                Enter 6-digit OTP sent to {identifier}
              </label>
              <input
                type="text"
                required
                inputMode="numeric"
                placeholder="123456"
                value={otp}
                onChange={(e) => setOtp(e.target.value)}
                className="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2 text-sm tracking-widest outline-none focus:border-indigo-500"
              />
            </div>
            <button
              type="submit"
              disabled={loading}
              className="w-full rounded-lg bg-indigo-600 py-2.5 text-sm font-semibold text-white hover:bg-indigo-700 disabled:opacity-60"
            >
              {loading ? "Verifying..." : "Verify & Sign In"}
            </button>
          </form>
        )}

        {message && (
          <p className="mt-4 rounded-lg bg-emerald-50 p-3 text-xs font-medium text-emerald-800">
            {message}
          </p>
        )}
        {error && (
          <p className="mt-4 rounded-lg bg-rose-50 p-3 text-xs font-medium text-rose-800">
            {error}
          </p>
        )}
      </div>
    </div>
  );
}
