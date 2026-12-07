export interface WaylCreateLinkInput {
  apiKey: string;
  env: "test" | "live";
  referenceId: string;
  totalIqd: number;
  label: string;
  webhookUrl: string;
  webhookSecret: string;
  redirectionUrl: string;
  customParameter?: string;
}

export interface WaylLinkData {
  id?: string;
  code?: string;
  referenceId?: string;
  env?: string;
  status?: string;
  paymentStatus?: string;
  total?: number;
  currency?: string;
  url?: string;
  redirectionUrl?: string;
  createdAt?: string;
  updatedAt?: string;
}

const WAYL_BASE_URL = "https://api.thewayl.com";

export async function createWaylPaymentLink(
  input: WaylCreateLinkInput,
): Promise<WaylLinkData> {
  const totalInt = Math.round(input.totalIqd);
  const payload = {
    env: input.env,
    referenceId: input.referenceId,
    total: totalInt,
    currency: "IQD",
    customParameter: input.customParameter ?? "",
    lineItem: [
      {
        label: input.label,
        amount: totalInt,
        type: "increase",
      },
    ],
    webhookUrl: input.webhookUrl,
    webhookSecret: input.webhookSecret,
    redirectionUrl: input.redirectionUrl,
  };

  const response = await fetch(`${WAYL_BASE_URL}/api/v1/links`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-WAYL-AUTHENTICATION": input.apiKey,
    },
    body: JSON.stringify(payload),
  });

  const rawText = await response.text();
  let parsed: Record<string, unknown> = {};
  try {
    parsed = JSON.parse(rawText) as Record<string, unknown>;
  } catch {
    throw new Error(`Wayl non-JSON response (${response.status})`);
  }

  if (!response.ok) {
    const errMsg = typeof parsed.message === "string"
      ? parsed.message
      : `Wayl API error (${response.status})`;
    throw new Error(errMsg);
  }

  const data = (parsed.data ?? parsed) as WaylLinkData;
  if (!data?.url) {
    throw new Error("Wayl API did not return checkout url");
  }
  return data;
}

export async function fetchWaylPaymentLink(
  apiKey: string,
  referenceId: string,
): Promise<WaylLinkData> {
  const response = await fetch(
    `${WAYL_BASE_URL}/api/v1/links/${encodeURIComponent(referenceId)}`,
    {
      method: "GET",
      headers: {
        "Content-Type": "application/json",
        "X-WAYL-AUTHENTICATION": apiKey,
      },
    },
  );

  const rawText = await response.text();
  let parsed: Record<string, unknown> = {};
  try {
    parsed = JSON.parse(rawText) as Record<string, unknown>;
  } catch {
    throw new Error(`Wayl lookup non-JSON response (${response.status})`);
  }

  if (!response.ok) {
    const errMsg = typeof parsed.message === "string"
      ? parsed.message
      : `Wayl lookup error (${response.status})`;
    throw new Error(errMsg);
  }

  return (parsed.data ?? parsed) as WaylLinkData;
}

export function extractWaylPayloadFields(
  payload: Record<string, unknown>,
): {
  referenceId: string | null;
  status: string | null;
  paymentStatus: string | null;
  total: number | null;
  currency: string | null;
  transactionId: string | null;
} {
  const nested = (typeof payload.data === "object" && payload.data !== null)
    ? (payload.data as Record<string, unknown>)
    : payload;

  const refRaw = nested.referenceId ?? payload.referenceId;
  const statusRaw = nested.status ?? payload.status;
  const paymentStatusRaw = nested.paymentStatus ?? payload.paymentStatus;
  const totalRaw = nested.total ?? payload.total ?? nested.amount ?? payload.amount;
  const currencyRaw = nested.currency ?? payload.currency;
  const txRaw = nested.id ?? payload.id ?? nested.code ?? payload.code;

  const parsedTotal = typeof totalRaw === "number"
    ? totalRaw
    : typeof totalRaw === "string" && totalRaw.trim() !== ""
    ? Number(totalRaw)
    : null;

  return {
    referenceId: typeof refRaw === "string" ? refRaw.trim() : null,
    status: typeof statusRaw === "string" ? statusRaw.trim() : null,
    paymentStatus: typeof paymentStatusRaw === "string"
      ? paymentStatusRaw.trim()
      : null,
    total: parsedTotal !== null && Number.isFinite(parsedTotal) ? parsedTotal : null,
    currency: typeof currencyRaw === "string" ? currencyRaw.trim() : null,
    transactionId: typeof txRaw === "string" ? txRaw.trim() : null,
  };
}
