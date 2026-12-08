# assets/

Images, sounds, music and fonts.

Code never uses file paths to assets directly. Every asset is looked up by
a logical id (for example `hero_nemo_idle`) through the asset registry, so
an art upgrade only changes the registry and the files here.
