import { redirect } from "next/navigation";
import { AdminSignInForm } from "@/components/auth-form";
import { getAdminContext } from "@/lib/admin-context";

export const instant = false;

export default async function AdminSignInPage() {
  if (await getAdminContext()) redirect("/admin");
  return <AdminSignInForm />;
}
