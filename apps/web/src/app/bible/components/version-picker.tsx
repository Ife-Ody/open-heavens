"use client";

import { bibleVersions } from "@repo/bible";
import { Button } from "@repo/ui/components/button";
import {
  Drawer,
  DrawerContent,
  DrawerHeader,
  DrawerTitle,
} from "@repo/ui/components/drawer";
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "@repo/ui/components/popover";
import { useMediaQuery } from "@repo/ui/hooks/use-media-query";
import { cn } from "@repo/ui/lib/utils";
import { Check, ChevronDown } from "lucide-react";
import { useRef, useState } from "react";

interface VersionPickerProps {
  version: string;
  onSelect: (version: string) => void;
}

/** The current version as a button, opening a sheet on mobile and a popover elsewhere. */
export function VersionPicker({ version, onSelect }: VersionPickerProps) {
  const { isMobile } = useMediaQuery();
  const [open, setOpen] = useState(false);
  const triggerRef = useRef<HTMLButtonElement>(null);

  const list = (
    <VersionList
      version={version}
      onSelect={(code) => {
        onSelect(code);
        setOpen(false);
      }}
    />
  );

  return (
    <>
      {/* The trigger always belongs to the popover, so the server and client markup match
          whatever the screen size turns out to be. */}
      <Popover open={open && !isMobile} onOpenChange={setOpen}>
        <PopoverTrigger asChild>
          <Button
            ref={triggerRef}
            variant="outline"
            size="sm"
            className="h-8 rounded-r-none font-normal"
            aria-label={`Bible version, ${version.toUpperCase()}`}
          >
            {version.toUpperCase()}
            <ChevronDown className="size-4 opacity-50" />
          </Button>
        </PopoverTrigger>
        <PopoverContent
          className="w-96 rounded-2xl p-2"
          align="start"
          aria-label="Versions"
        >
          {list}
        </PopoverContent>
      </Popover>

      {isMobile && (
        <Drawer open={open} onOpenChange={setOpen}>
          <DrawerContent
            className="px-3 pb-6"
            aria-describedby={undefined}
            onCloseAutoFocus={() => triggerRef.current?.focus()}
          >
            <DrawerHeader className="px-3 pt-6 pb-3">
              <DrawerTitle className="text-xl">Versions</DrawerTitle>
            </DrawerHeader>
            <div className="overflow-y-auto">{list}</div>
          </DrawerContent>
        </Drawer>
      )}
    </>
  );
}

function VersionList({ version, onSelect }: VersionPickerProps) {
  return (
    <ul className="flex flex-col gap-1">
      {bibleVersions.map(({ code, name, shortName, publisher, year }) => {
        const selected = code === version;
        return (
          <li key={code}>
            {/* Tinted with the foreground: `accent` is all but invisible on the light background. */}
            <button
              type="button"
              aria-current={selected || undefined}
              onClick={() => onSelect(code)}
              className={cn(
                "flex w-full items-center gap-4 rounded-2xl border border-transparent p-3 text-left transition-colors hover:bg-foreground/5 focus-visible:ring-[3px] focus-visible:ring-inset focus-visible:ring-ring/50 focus-visible:outline-none",
                selected && "border-foreground/10 bg-foreground/5",
              )}
            >
              <span
                aria-hidden
                className={cn(
                  "flex size-16 shrink-0 items-center justify-center rounded-lg border border-transparent font-serif font-semibold",
                  selected ? "border-foreground/20" : "bg-foreground/5",
                )}
              >
                {shortName}
              </span>
              <span className="flex min-w-0 flex-1 flex-col gap-0.5">
                <span className="text-xs text-muted-foreground">
                  {[publisher, year].filter(Boolean).join(" · ")}
                </span>
                <span className="font-medium">{name}</span>
              </span>
              {selected && <Check aria-hidden className="size-4 shrink-0" />}
            </button>
          </li>
        );
      })}
    </ul>
  );
}
