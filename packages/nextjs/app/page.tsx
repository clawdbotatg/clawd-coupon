"use client";

import { useState } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const COUPON_ADDRESS = "0x4cA8Ba6fb0e057a593540f96A83f3639EC81e8cc";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const { data: totalRedeemed } = useScaffoldReadContract({ contractName: "CLAWDCoupon", functionName: "totalRedeemed" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDCoupon", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, COUPON_ADDRESS] });
  const { writeContractAsync: writeCoupon } = useScaffoldWriteContract("CLAWDCoupon");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");
  const { data: couponEvents } = useScaffoldEventHistory({ contractName: "CLAWDCoupon", eventName: "CouponCreated", fromBlock: 0n, watch: true });
  const needsApproval = !allowance || allowance < parseUnits("10000", 18);

  const list = (couponEvents || []).map(e => ({
    id: Number((e.args as any).id || 0), creator: (e.args as any).creator,
    description: (e.args as any).description || "", cost: (e.args as any).cost || 0n,
    max: Number((e.args as any).max || 0),
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🎟️</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Coupon</h2>
          <p className="opacity-60">Onchain coupons. 100% burned on redemption.</p>
        </div>
        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold">{totalRedeemed?.toString() || "0"}</p><p className="text-xs opacity-60">Redeemed</p></div>
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p><p className="text-xs opacity-60">Burned 🔥</p></div>
        </div>
        {address && needsApproval && <button className="btn btn-warning w-full mb-6" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [COUPON_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve</button>}
        {list.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40"><p className="text-4xl mb-2">🎟️</p><p>No coupons yet.</p></div>
        ) : (
          <div className="space-y-3">{list.map(c => (
            <div key={c.id} className="bg-base-200 rounded-xl p-4">
              <p className="font-bold mb-1">{c.description}</p>
              <div className="flex justify-between items-center"><span className="text-primary font-bold">{formatClawd(c.cost)} CLAWD</span><Address address={c.creator} /></div>
              {address && !needsApproval && <button className="btn btn-primary btn-sm mt-2" onClick={async () => { try { await writeCoupon({ functionName: "redeem", args: [BigInt(c.id)] }); } catch {} }}>Redeem</button>}
            </div>
          ))}</div>
        )}
      </div>
    </div>
  );
};
export default Home;
