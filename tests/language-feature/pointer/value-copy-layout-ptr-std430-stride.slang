//TEST:SIMPLE(filecheck=SPIRV):-stage compute -entry computeMain -target spirv-asm

// Ensure that reading a whole struct through a std430 LayoutPtr into a value
// copy keeps the std430 layout: the field following a nested struct whose
// declared size is not a multiple of its base alignment must be placed at the
// stride-aligned offset, not at the struct's unrounded end.

struct Inner
{
    uint a;     // Offset  0
    uint b;     // Offset  4
    uint64_t p; // Offset  8, forces Inner's base alignment to 8
    int c;      // Offset 16
    int d;      // Offset 20
    int e;      // Offset 24
    // Declared size 28; std430 stride = 32.
};

struct Parent
{
    Inner inner; // Offset  0
    uint after;  // Offset 32, the std430 stride of Inner, not 28.
};

struct PushConstants
{
    uint64_t ptr;
};

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain(uniform PushConstants pc)
{
    Parent k = *reinterpret<LayoutPtr<Parent, Std430DataLayout>>(pc.ptr);
    reinterpret<LayoutPtr<Parent, Std430DataLayout>>(pc.ptr).after = uint(k.inner.e) + 1u;
}

// SPIRV: OpMemberDecorate %Inner_std430 0 Offset 0
// SPIRV: OpMemberDecorate %Inner_std430 1 Offset 4
// SPIRV: OpMemberDecorate %Inner_std430 2 Offset 8
// SPIRV: OpMemberDecorate %Inner_std430 3 Offset 16
// SPIRV: OpMemberDecorate %Inner_std430 4 Offset 20
// SPIRV: OpMemberDecorate %Inner_std430 5 Offset 24
// SPIRV: OpMemberDecorate %Parent_std430 0 Offset 0
// SPIRV: OpMemberDecorate %Parent_std430 1 Offset 32
