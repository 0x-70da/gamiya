export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.1"
  }
  public: {
    Tables: {
      activity_events: {
        Row: {
          actor_id: string | null
          created_at: string
          event_type: string
          gamiya_id: string
          id: string
          payload: NonNullable<Json>
        }
        ComputedFields: never
        Insert: {
          actor_id?: string | null
          created_at?: string
          event_type: string
          gamiya_id: string
          id?: string
          payload?: NonNullable<Json>
        }
        Update: {
          actor_id?: string | null
          created_at?: string
          event_type?: string
          gamiya_id?: string
          id?: string
          payload?: NonNullable<Json>
        }
        Relationships: [
          {
            foreignKeyName: "activity_events_actor_id_fkey"
            columns: ["actor_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "activity_events_gamiya_id_fkey"
            columns: ["gamiya_id"]
            isOneToOne: false
            referencedRelation: "gamiyas"
            referencedColumns: ["id"]
          },
        ]
      }
      contributions: {
        Row: {
          amount: number
          claimed_at: string | null
          confirmed_at: string | null
          confirmed_by: string | null
          gamiya_id: string
          id: string
          reject_reason: string | null
          rejected_at: string | null
          round_id: string
          status: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          amount: number
          claimed_at?: string | null
          confirmed_at?: string | null
          confirmed_by?: string | null
          gamiya_id: string
          id?: string
          reject_reason?: string | null
          rejected_at?: string | null
          round_id: string
          status?: string
          user_id: string
        }
        Update: {
          amount?: number
          claimed_at?: string | null
          confirmed_at?: string | null
          confirmed_by?: string | null
          gamiya_id?: string
          id?: string
          reject_reason?: string | null
          rejected_at?: string | null
          round_id?: string
          status?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "contributions_confirmed_by_fkey"
            columns: ["confirmed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "contributions_gamiya_id_round_id_fkey"
            columns: ["gamiya_id", "round_id"]
            isOneToOne: false
            referencedRelation: "rounds"
            referencedColumns: ["gamiya_id", "id"]
          },
          {
            foreignKeyName: "contributions_gamiya_id_user_id_fkey"
            columns: ["gamiya_id", "user_id"]
            isOneToOne: false
            referencedRelation: "memberships"
            referencedColumns: ["gamiya_id", "user_id"]
          },
        ]
      }
      device_tokens: {
        Row: {
          created_at: string
          id: string
          last_seen_at: string
          locale: string | null
          platform: string
          token: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          last_seen_at?: string
          locale?: string | null
          platform: string
          token: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          last_seen_at?: string
          locale?: string | null
          platform?: string
          token?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "device_tokens_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      draw_records: {
        Row: {
          algorithm: string
          created_at: string
          gamiya_id: string
          id: string
          result_order: string[]
          seed: string
        }
        ComputedFields: never
        Insert: {
          algorithm: string
          created_at?: string
          gamiya_id: string
          id?: string
          result_order: string[]
          seed: string
        }
        Update: {
          algorithm?: string
          created_at?: string
          gamiya_id?: string
          id?: string
          result_order?: string[]
          seed?: string
        }
        Relationships: [
          {
            foreignKeyName: "draw_records_gamiya_id_fkey"
            columns: ["gamiya_id"]
            isOneToOne: true
            referencedRelation: "gamiyas"
            referencedColumns: ["id"]
          },
        ]
      }
      gamiyas: {
        Row: {
          contribution_amount: number
          created_at: string
          currency: string
          frequency: string
          id: string
          max_members: number
          name: string
          organizer_id: string
          payout_order_mode: string
          start_date: string
          status: string
        }
        ComputedFields: never
        Insert: {
          contribution_amount: number
          created_at?: string
          currency?: string
          frequency: string
          id?: string
          max_members: number
          name: string
          organizer_id: string
          payout_order_mode: string
          start_date: string
          status?: string
        }
        Update: {
          contribution_amount?: number
          created_at?: string
          currency?: string
          frequency?: string
          id?: string
          max_members?: number
          name?: string
          organizer_id?: string
          payout_order_mode?: string
          start_date?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "gamiyas_organizer_id_fkey"
            columns: ["organizer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      invites: {
        Row: {
          code: string
          created_at: string
          created_by: string | null
          expires_at: string | null
          gamiya_id: string
          id: string
          revoked_at: string | null
        }
        ComputedFields: never
        Insert: {
          code: string
          created_at?: string
          created_by?: string | null
          expires_at?: string | null
          gamiya_id: string
          id?: string
          revoked_at?: string | null
        }
        Update: {
          code?: string
          created_at?: string
          created_by?: string | null
          expires_at?: string | null
          gamiya_id?: string
          id?: string
          revoked_at?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "invites_created_by_fkey"
            columns: ["created_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "invites_gamiya_id_fkey"
            columns: ["gamiya_id"]
            isOneToOne: false
            referencedRelation: "gamiyas"
            referencedColumns: ["id"]
          },
        ]
      }
      memberships: {
        Row: {
          gamiya_id: string
          joined_at: string
          payout_position: number | null
          role: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          gamiya_id: string
          joined_at?: string
          payout_position?: number | null
          role: string
          user_id: string
        }
        Update: {
          gamiya_id?: string
          joined_at?: string
          payout_position?: number | null
          role?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "memberships_gamiya_id_fkey"
            columns: ["gamiya_id"]
            isOneToOne: false
            referencedRelation: "gamiyas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "memberships_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      notification_preferences: {
        Row: {
          created_at: string
          muted_until: string | null
          reminders_enabled: boolean
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          muted_until?: string | null
          reminders_enabled?: boolean
          user_id: string
        }
        Update: {
          created_at?: string
          muted_until?: string | null
          reminders_enabled?: boolean
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notification_preferences_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: true
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      notifications: {
        Row: {
          attempts: number
          created_at: string
          data: NonNullable<Json>
          dedupe_key: string
          gamiya_id: string | null
          id: string
          last_attempt_at: string | null
          last_error: string | null
          next_attempt_at: string | null
          read_at: string | null
          sent_at: string | null
          status: string
          type: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          attempts?: number
          created_at?: string
          data?: NonNullable<Json>
          dedupe_key: string
          gamiya_id?: string | null
          id?: string
          last_attempt_at?: string | null
          last_error?: string | null
          next_attempt_at?: string | null
          read_at?: string | null
          sent_at?: string | null
          status?: string
          type: string
          user_id: string
        }
        Update: {
          attempts?: number
          created_at?: string
          data?: NonNullable<Json>
          dedupe_key?: string
          gamiya_id?: string | null
          id?: string
          last_attempt_at?: string | null
          last_error?: string | null
          next_attempt_at?: string | null
          read_at?: string | null
          sent_at?: string | null
          status?: string
          type?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notifications_gamiya_id_fkey"
            columns: ["gamiya_id"]
            isOneToOne: false
            referencedRelation: "gamiyas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notifications_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      profiles: {
        Row: {
          created_at: string
          display_name: string
          id: string
          locale: string
          phone: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          display_name: string
          id: string
          locale?: string
          phone?: string | null
          updated_at?: string
        }
        Update: {
          created_at?: string
          display_name?: string
          id?: string
          locale?: string
          phone?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      rounds: {
        Row: {
          due_date: string
          gamiya_id: string
          id: string
          recipient_id: string
          round_number: number
          status: string
        }
        ComputedFields: never
        Insert: {
          due_date: string
          gamiya_id: string
          id?: string
          recipient_id: string
          round_number: number
          status?: string
        }
        Update: {
          due_date?: string
          gamiya_id?: string
          id?: string
          recipient_id?: string
          round_number?: number
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "rounds_gamiya_id_fkey"
            columns: ["gamiya_id"]
            isOneToOne: false
            referencedRelation: "gamiyas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "rounds_gamiya_id_recipient_id_fkey"
            columns: ["gamiya_id", "recipient_id"]
            isOneToOne: true
            referencedRelation: "memberships"
            referencedColumns: ["gamiya_id", "user_id"]
          },
        ]
      }
    }
    Views: {
      contribution_status: {
        Row: {
          amount: number | null
          claimed_at: string | null
          confirmed_at: string | null
          confirmed_by: string | null
          contribution_id: string | null
          due_date: string | null
          gamiya_id: string | null
          overdue: boolean | null
          reject_reason: string | null
          rejected_at: string | null
          round_id: string | null
          round_number: number | null
          status: string | null
          user_id: string | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "contributions_confirmed_by_fkey"
            columns: ["confirmed_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "contributions_gamiya_id_round_id_fkey"
            columns: ["gamiya_id", "round_id"]
            isOneToOne: false
            referencedRelation: "rounds"
            referencedColumns: ["gamiya_id", "id"]
          },
          {
            foreignKeyName: "contributions_gamiya_id_user_id_fkey"
            columns: ["gamiya_id", "user_id"]
            isOneToOne: false
            referencedRelation: "memberships"
            referencedColumns: ["gamiya_id", "user_id"]
          },
        ]
      }
    }
    Functions: {
      activity_feed: {
        Args: {
          p_before_created_at?: string
          p_before_id?: string
          p_gamiya_id: string
          p_limit?: number
        }
        Returns: {
          actor_id: string
          actor_name: string
          created_at: string
          event_type: string
          gamiya_id: string
          id: string
          payload: Json
        }[]
      }
      cancel_gamiya: { Args: { p_gamiya_id: string }; Returns: undefined }
      claim_contribution: {
        Args: { p_contribution_id: string }
        Returns: undefined
      }
      confirm_contribution: {
        Args: { p_contribution_id: string }
        Returns: undefined
      }
      create_gamiya: {
        Args: {
          p_contribution_amount: number
          p_frequency: string
          p_max_members: number
          p_name: string
          p_payout_order_mode: string
          p_start_date: string
        }
        Returns: string
      }
      create_invite: {
        Args: { p_expires_at?: string; p_gamiya_id: string }
        Returns: string
      }
      enqueue_due_reminders: { Args: { p_now?: string }; Returns: number }
      join_gamiya: { Args: { p_code: string }; Returns: string }
      leave_gamiya: { Args: { p_gamiya_id: string }; Returns: undefined }
      ledger_export: {
        Args: { p_gamiya_id: string }
        Returns: {
          amount: number
          claimed_at: string
          confirmed_at: string
          due_date: string
          payer_id: string
          payer_name: string
          recipient_id: string
          recipient_name: string
          round_number: number
          status: string
        }[]
      }
      mark_notification_read: {
        Args: { p_notification_id: string }
        Returns: undefined
      }
      member_statement: {
        Args: { p_gamiya_id: string }
        Returns: {
          display_name: string
          next_receive_due: string
          paid_amount: number
          paid_count: number
          pending_amount: number
          pending_count: number
          role: string
          to_receive_amount: number
          to_receive_count: number
          user_id: string
        }[]
      }
      my_data_export: { Args: Record<PropertyKey, never>; Returns: Json }
      my_dues: {
        Args: Record<PropertyKey, never>
        Returns: {
          amount: number
          contribution_id: string
          due_date: string
          gamiya_id: string
          gamiya_name: string
          overdue: boolean
          reject_reason: string
          round_id: string
          round_number: number
          status: string
        }[]
      }
      ping: { Args: Record<PropertyKey, never>; Returns: string }
      redispatch_notifications: { Args: { p_now?: string }; Returns: number }
      register_device_token: {
        Args: { p_locale: string; p_platform: string; p_token: string }
        Returns: undefined
      }
      reject_contribution: {
        Args: { p_contribution_id: string; p_reason: string }
        Returns: undefined
      }
      remove_member: {
        Args: { p_gamiya_id: string; p_user_id: string }
        Returns: undefined
      }
      reorder_payout: {
        Args: { p_gamiya_id: string; p_user_ids: string[] }
        Returns: undefined
      }
      revoke_invite: { Args: { p_invite_id: string }; Returns: undefined }
      set_notification_preferences: {
        Args: { p_muted_until: string; p_reminders_enabled: boolean }
        Returns: undefined
      }
      start_gamiya: { Args: { p_gamiya_id: string }; Returns: undefined }
      unregister_device_token: { Args: { p_token: string }; Returns: undefined }
      update_gamiya_draft: {
        Args: {
          p_contribution_amount: number
          p_frequency: string
          p_gamiya_id: string
          p_max_members: number
          p_name: string
          p_payout_order_mode: string
          p_start_date: string
        }
        Returns: undefined
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {},
  },
} as const
